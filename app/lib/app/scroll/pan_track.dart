import "dart:collection";

import "package:flutter/gestures.dart";

typedef PanPoint = ({Duration at, Offset pan, double scale, double rotation});

extension PanPoints on PanPoint {
  PanPoint toward(PanPoint next, Duration at) {
    final span = (next.at - this.at).inMicroseconds;
    final t = span <= 0 ? 1.0 : (at - this.at).inMicroseconds / span;
    return (
      at: at,
      pan: Offset.lerp(pan, next.pan, t)!,
      scale: scale + (next.scale - scale) * t,
      rotation: rotation + (next.rotation - rotation) * t,
    );
  }
}

final class PanTrack {
  final _queue = ListQueue<PointerEvent>();
  final List<PanPoint> _path = [];
  PanPoint? _shown;
  PointerPanZoomUpdateEvent? _template;
  Duration? _skew;

  static const _slope = Duration(milliseconds: 16);

  /// macOS reports trackpad steps at a steady pace but with noisy sizes
  /// (measured on the owner's MacBook: 17% of neighbouring steps differ more
  /// than twofold, and their timestamps don't explain it), so interpolating
  /// by time passes the noise through. Each frame shows the finger's path
  /// averaged over this window instead: a fixed delay of half the window at
  /// any speed, and no lag that grows with speed.
  static const window = Duration(milliseconds: 25);
  static const _taps = 9;

  bool get waiting => _queue.isNotEmpty;

  bool get done => _queue.isEmpty && _shown == null;

  void receive(PointerEvent event, Duration now) {
    final skew = event.timeStamp - now;
    final known = _skew;
    _skew = event is PointerPanZoomStartEvent || known == null || skew > known
        ? skew
        : known;
    if (event case final PointerPanZoomUpdateEvent update) {
      _template = update;
    }
    _queue.add(event);
  }

  void _consumeUntil(Duration at) {
    while (_queue.isNotEmpty) {
      final next = _queue.first;
      if (next is! PointerPanZoomUpdateEvent || next.timeStamp > at) {
        return;
      }
      _path.add(_point(next));
      _queue.removeFirst();
    }
  }

  /// The finger's path at [at]: interpolated between received points, held
  /// at the ends, heading toward [next] past the last one.
  PanPoint _pathAt(Duration at, PanPoint? next) {
    final path = _path;
    if (at <= path.first.at) {
      return path.first;
    }
    final last = path.last;
    if (at >= last.at) {
      return next == null || at >= next.at
          ? (next ?? last)
          : last.toward(next, at);
    }
    var low = 0;
    var high = path.length - 1;
    while (high - low > 1) {
      final middle = (low + high) ~/ 2;
      if (path[middle].at <= at) {
        low = middle;
      } else {
        high = middle;
      }
    }
    return path[low].toward(path[high], at);
  }

  /// The path averaged over [window] ending at [at].
  PanPoint _smoothed(Duration at, PanPoint? next) {
    var pan = Offset.zero;
    var scale = 0.0;
    var rotation = 0.0;
    for (var tap = 0; tap < _taps; tap++) {
      final point = _pathAt(at - window * (tap / (_taps - 1)), next);
      pan += point.pan;
      scale += point.scale;
      rotation += point.rotation;
    }
    return (
      at: at,
      pan: pan / _taps.toDouble(),
      scale: scale / _taps,
      rotation: rotation / _taps,
    );
  }

  PanPoint _point(PointerPanZoomUpdateEvent event) => (
    at: event.timeStamp,
    pan: event.pan,
    scale: event.scale,
    rotation: event.rotation,
  );

  void sample(Duration frame, void Function(PointerEvent) dispatch) {
    final at = frame + (_skew ?? Duration.zero);
    while (_queue.isNotEmpty) {
      switch (_queue.first) {
        case final PointerPanZoomStartEvent start:
          if (start.timeStamp > at) {
            return;
          }
          _queue.removeFirst();
          dispatch(start);
          final origin = (
            at: start.timeStamp,
            pan: Offset.zero,
            scale: 1.0,
            rotation: 0.0,
          );
          _path
            ..clear()
            ..add(origin);
          _shown = origin;
        case final PointerPanZoomUpdateEvent update when _path.isEmpty:
          _queue.removeFirst();
          dispatch(update);
        case PointerPanZoomUpdateEvent():
          _consumeUntil(at);
          switch (_queue.firstOrNull) {
            case final PointerPanZoomUpdateEvent next:
              _show(_smoothed(at, _point(next)), dispatch);
              return;
            case PointerPanZoomEndEvent():
              break;
            case _:
              _show(_smoothed(at, null), dispatch);
              return;
          }
        case final PointerPanZoomEndEvent end:
          _release(end, at, dispatch);
        case final other:
          _queue.removeFirst();
          dispatch(other);
      }
    }
  }

  void _release(
    PointerPanZoomEndEvent end,
    Duration at,
    void Function(PointerEvent) dispatch,
  ) {
    if (_shown != null && _path.isNotEmpty) {
      _show(_smoothed(at, _ahead(at)), dispatch);
    }
    _queue.removeFirst();
    dispatch(
      PointerPanZoomEndEvent(
        viewId: end.viewId,
        timeStamp: at,
        device: end.device,
        pointer: end.pointer,
        position: end.position,
        embedderId: end.embedderId,
        synthesized: end.synthesized,
      ),
    );
    _path.clear();
    _shown = null;
  }

  /// Where the finger was heading at [at] when it lifted: its last point
  /// carried on at its speed over the last [_slope], so the release frame
  /// doesn't read a finger that stopped dead.
  PanPoint? _ahead(Duration at) {
    final last = _path.last;
    if (at <= last.at) {
      return null;
    }
    final back = last.at - _slope;
    final from = _path.lastWhere(
      (point) => point.at <= back,
      orElse: () => _path.first,
    );
    final span = (last.at - from.at).inMicroseconds;
    if (span <= 0) {
      return null;
    }
    final speed = (last.pan - from.pan) / span.toDouble();
    return (
      at: at,
      pan: last.pan + speed * (at - last.at).inMicroseconds.toDouble(),
      scale: last.scale,
      rotation: last.rotation,
    );
  }

  void _show(PanPoint point, void Function(PointerEvent) dispatch) {
    final shown = _shown;
    final template = _template;
    _shown = point;
    if (shown == null ||
        template == null ||
        (point.pan == shown.pan &&
            point.scale == shown.scale &&
            point.rotation == shown.rotation)) {
      return;
    }
    dispatch(
      PointerPanZoomUpdateEvent(
        viewId: template.viewId,
        timeStamp: point.at,
        device: template.device,
        pointer: template.pointer,
        position: template.position,
        embedderId: template.embedderId,
        pan: point.pan,
        panDelta: point.pan - shown.pan,
        scale: point.scale,
        rotation: point.rotation,
        synthesized: template.synthesized,
      ),
    );
  }
}
