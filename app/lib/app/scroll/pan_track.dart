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
              _show(_path.last.toward(_point(next), at), dispatch);
              return;
            case PointerPanZoomEndEvent():
              break;
            case _:
              _show(_path.last, dispatch);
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
    final shown = _shown;
    if (shown != null && _path.isNotEmpty) {
      final last = _path.last;
      final ahead = shown.at < last.at ? at - last.at : Duration.zero;
      final back = last.at - _slope;
      final from = _path.lastWhere(
        (point) => point.at <= back,
        orElse: () => _path.first,
      );
      final span = (last.at - from.at).inMicroseconds;
      final speed = span <= 0
          ? Offset.zero
          : (last.pan - from.pan) / span.toDouble();
      _show((
        at: at,
        pan: last.pan + speed * ahead.inMicroseconds.toDouble(),
        scale: last.scale,
        rotation: last.rotation,
      ), dispatch);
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
