import "dart:async";
import "dart:io";
import "dart:ui" show FramePhase;

import "package:flutter/gestures.dart";
import "package:flutter/scheduler.dart";
import "package:material_ui/material_ui.dart";

class FrameLog extends StatefulWidget {
  const FrameLog({required this.child, super.key});

  final Widget child;

  static const budget = Duration(microseconds: 8333);
  static const limit = 1024 * 1024;

  @override
  State<FrameLog> createState() => _FrameLogState();
}

class _FrameLogState extends State<FrameLog> {
  final _file = File(
    Platform.environment["DESK_FRAME_LOG"] ??
        "${Platform.environment["HOME"]}/Library/Logs/desk-frames.log",
  );
  Timer? _tick;
  var _frames = 0;
  var _slow = 0;
  var _worstBuild = Duration.zero;
  var _worstRaster = Duration.zero;
  var _wheel = 0;
  var _pan = 0;
  final _kinds = <String>{};
  final _steps = <double>[];
  var _jumps = 0.0;
  var _jumpCount = 0;
  final _lastPixels = <int, double>{};
  Duration? _lastPan;
  final _panGaps = <double>[];
  final _frameSteps = <double>[];
  int? _activeKey;
  double? _framePixels;
  int? _slot;
  var _slotMove = 0.0;
  int? _lastVsync;
  var _skipped = 0;
  var _worstGap = 0.0;
  final _trace = StringBuffer();
  final _traceFile = File(switch (Platform.environment["DESK_FRAME_LOG"]) {
    final String log => "$log.trace",
    null =>
      "${Platform.environment["HOME"]}/Library/Logs/desk-scroll-trace.log",
  });
  Duration? _lastScrollAt;

  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addTimingsCallback(_timed);
    SchedulerBinding.instance.addPersistentFrameCallback(_framed);
    GestureBinding.instance.pointerRouter.addGlobalRoute(_pointed);
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => _flush());
  }

  void _timed(List<FrameTiming> timings) {
    for (final timing in timings) {
      _frames++;
      final vsync = timing.timestampInMicroseconds(FramePhase.vsyncStart);
      final last = _lastVsync;
      if (last != null) {
        final gap = (vsync - last) / 1000;
        final budget = FrameLog.budget.inMicroseconds / 1000;
        if (gap > budget * 1.5 && gap < 250) {
          _skipped += (gap / budget).round() - 1;
        }
        if (gap < 250 && gap > _worstGap) {
          _worstGap = gap;
        }
      }
      _lastVsync = vsync;
      if (timing.buildDuration > FrameLog.budget ||
          timing.rasterDuration > FrameLog.budget) {
        _slow++;
      }
      if (timing.buildDuration > _worstBuild) {
        _worstBuild = timing.buildDuration;
      }
      if (timing.rasterDuration > _worstRaster) {
        _worstRaster = timing.rasterDuration;
      }
    }
  }

  void _pointed(PointerEvent event) {
    switch (event) {
      case PointerScrollEvent():
        _wheel++;
        _kinds.add("scroll:${event.kind.name}");
      case PointerPanZoomUpdateEvent():
        _pan++;
        _kinds.add("panzoom:${event.kind.name}");
        final last = _lastPan;
        if (last != null) {
          _panGaps.add((event.timeStamp - last).inMicroseconds / 1000);
        }
        _lastPan = event.timeStamp;
      case PointerPanZoomEndEvent():
        _lastPan = null;
      case PointerScrollInertiaCancelEvent():
        _kinds.add("inertia-cancel");
      default:
    }
  }

  void _framed(Duration _) {
    final time = SchedulerBinding.instance.currentSystemFrameTimeStamp;
    final key = _activeKey;
    final pixels = key == null ? null : _lastPixels[key];
    final scrolled = _lastScrollAt;
    if (pixels != null &&
        scrolled != null &&
        time - scrolled < const Duration(milliseconds: 400)) {
      _trace.writeln(
        "${time.inMicroseconds} ${pixels.toStringAsFixed(2)} "
        "${_lastPan == null ? "glide" : "drag"}",
      );
    }
    final before = _framePixels;
    _framePixels = pixels;
    if (_lastPan == null || pixels == null || before == null) {
      _slot = null;
      _slotMove = 0;
      return;
    }
    final slot = time.inMicroseconds ~/ FrameLog.budget.inMicroseconds;
    final current = _slot;
    if (current != null && slot != current) {
      _frameSteps.add(_slotMove);
      for (var gap = current + 1; gap < slot; gap++) {
        _frameSteps.add(0);
      }
      _slotMove = 0;
    }
    _slot = slot;
    _slotMove += (pixels - before).abs();
  }

  bool _scrolled(ScrollNotification note) {
    final key = note.context.hashCode;
    _activeKey = key;
    final pixels = note.metrics.pixels;
    final before = _lastPixels[key];
    _lastScrollAt = SchedulerBinding.instance.currentSystemFrameTimeStamp;
    if (note is ScrollUpdateNotification) {
      final delta = note.scrollDelta ?? 0;
      _steps.add(delta.abs());
      if (before != null) {
        final unexplained = (pixels - before - delta).abs();
        if (unexplained > 0.5) {
          _jumps += unexplained;
          _jumpCount++;
        }
      }
    }
    _lastPixels[key] = pixels;
    return false;
  }

  String _stats(List<double> values) {
    if (values.isEmpty) {
      return "-";
    }
    final sorted = [...values]..sort();
    final mean = values.reduce((a, b) => a + b) / values.length;
    return "n=${values.length} mean=${mean.toStringAsFixed(1)} "
        "min=${sorted.first.toStringAsFixed(1)} "
        "max=${sorted.last.toStringAsFixed(1)}";
  }

  void _flush() {
    if (_frames == 0 && _wheel == 0 && _pan == 0) {
      return;
    }
    final line =
        "${DateTime.now().toIso8601String()} frames=$_frames slow=$_slow "
        "worstBuild=${_worstBuild.inMicroseconds / 1000}ms "
        "worstRaster=${_worstRaster.inMicroseconds / 1000}ms "
        "scrollEvents=$_wheel panZoom=$_pan kinds=${_kinds.join(",")} "
        "steps[${_stats(_steps)}] "
        "jumps=$_jumpCount/${_jumps.toStringAsFixed(1)}px "
        "panGapMs[${_stats(_panGaps)}] "
        "skipped=$_skipped worstGap=${_worstGap.toStringAsFixed(1)}ms "
        "frameSteps[${_stats(_frameSteps)} "
        "still=${_frameSteps.where((step) => step < 0.05).length}]\n";
    _frames = 0;
    _slow = 0;
    _worstBuild = Duration.zero;
    _worstRaster = Duration.zero;
    _wheel = 0;
    _pan = 0;
    _kinds.clear();
    _steps.clear();
    _panGaps.clear();
    _frameSteps.clear();
    _skipped = 0;
    _worstGap = 0;
    if (_trace.isNotEmpty) {
      if (_traceFile.existsSync() && _traceFile.lengthSync() > FrameLog.limit) {
        _traceFile.renameSync("${_traceFile.path}.1");
      }
      _traceFile.writeAsStringSync(
        _trace.toString(),
        mode: FileMode.append,
        flush: true,
      );
      _trace.clear();
    }
    _jumps = 0;
    _jumpCount = 0;
    if (_file.existsSync() && _file.lengthSync() > FrameLog.limit) {
      _file.renameSync("${_file.path}.1");
    }
    _file.writeAsStringSync(line, mode: FileMode.append, flush: true);
  }

  @override
  void dispose() {
    _tick?.cancel();
    SchedulerBinding.instance.removeTimingsCallback(_timed);
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_pointed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollNotification>(
        onNotification: _scrolled,
        child: widget.child,
      );
}
