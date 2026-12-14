import "dart:async";
import "dart:developer" show Timeline;
import "dart:io";
import "dart:typed_data";
import "dart:ui" show FramePhase, FrameTiming;

import "package:flutter/gestures.dart";
import "package:flutter/scheduler.dart";

/// Records frame and input timing while armed: creating [arm] starts it
/// within a second, creating [trigger] writes what was recorded to
/// ~/Library/Logs/desk-frames-<time>.tsv and stops. Unarmed it only looks for
/// those two files once a second. The writing is asynchronous, so recording
/// never touches the frames it measures.
///
/// Three tables, all in microseconds on the engine's monotonic clock:
/// - frames: each frame's phases from [FrameTiming];
/// - begins: each frame the framework began, and whether another frame was
///   already scheduled when it ended (an animation or a drag still running);
/// - events: each pointer event's OS timestamp and when Dart handled it;
/// - stalls: when a 4 ms heartbeat timer ran late, i.e. the Dart thread (the
///   macOS main thread) was busy with something other than a frame.
final class FrameRecord {
  FrameRecord._();

  static final instance = FrameRecord._();

  static final arm = File("/tmp/desk-frames-record");
  static final trigger = File("/tmp/desk-frames-dump");

  static const _frames = 30000;
  static const _begins = 30000;
  static const _events = 30000;
  static const _stalls = 4000;

  final _frame = Int64List(_frames * 7);
  var _frameAt = 0;
  final _begin = Int64List(_begins * 3);
  var _beginAt = 0;
  final _event = Int64List(_events * 5);
  var _eventAt = 0;
  final _stall = Int64List(_stalls * 2);
  var _stallAt = 0;
  int? _beat;
  var _writing = false;
  var _armed = false;
  Timer? _heart;

  static const _heartbeat = Duration(milliseconds: 4);

  void start() {
    SchedulerBinding.instance.addPersistentFrameCallback(_began);
    Timer.periodic(const Duration(seconds: 1), (_) => _check());
  }

  void _start() {
    _armed = true;
    _frameAt = _beginAt = _eventAt = _stallAt = 0;
    _beat = null;
    SchedulerBinding.instance.addTimingsCallback(_timed);
    GestureBinding.instance.pointerRouter.addGlobalRoute(_pointed);
    _heart = Timer.periodic(_heartbeat, _beating);
  }

  void _stop() {
    _armed = false;
    SchedulerBinding.instance.removeTimingsCallback(_timed);
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_pointed);
    _heart?.cancel();
    _heart = null;
  }

  void _timed(List<FrameTiming> timings) {
    for (final timing in timings) {
      final at = (_frameAt % _frames) * 7;
      _frame
        ..[at] = timing.frameNumber
        ..[at + 1] = timing.timestampInMicroseconds(FramePhase.vsyncStart)
        ..[at + 2] = timing.timestampInMicroseconds(FramePhase.buildStart)
        ..[at + 3] = timing.timestampInMicroseconds(FramePhase.buildFinish)
        ..[at + 4] = timing.timestampInMicroseconds(FramePhase.rasterStart)
        ..[at + 5] = timing.timestampInMicroseconds(FramePhase.rasterFinish)
        ..[at + 6] = timing.layerCacheCount;
      _frameAt++;
    }
  }

  void _began(Duration _) {
    if (!_armed) {
      return;
    }
    final binding = SchedulerBinding.instance;
    final at = (_beginAt % _begins) * 3;
    _begin
      ..[at] = binding.currentSystemFrameTimeStamp.inMicroseconds
      ..[at + 1] = Timeline.now;
    final slot = at + 2;
    binding.addPostFrameCallback((_) {
      _begin[slot] = binding.hasScheduledFrame ? 1 : 0;
    });
    _beginAt++;
  }

  /// An event as macOS delivered it, before any resampling.
  void arrived(PointerEvent event) {
    if (_armed) {
      _note(event, 0);
    }
  }

  void _pointed(PointerEvent event) => _note(event, 1);

  void _note(PointerEvent event, int stage) {
    final at = (_eventAt % _events) * 5;
    _event
      ..[at] = switch (event) {
        PointerPanZoomStartEvent() => 1,
        PointerPanZoomUpdateEvent() => 2,
        PointerPanZoomEndEvent() => 3,
        PointerScrollEvent() => 4,
        PointerScrollInertiaCancelEvent() => 5,
        PointerHoverEvent() => 6,
        PointerMoveEvent() => 7,
        PointerDownEvent() => 8,
        PointerUpEvent() => 9,
        _ => 0,
      }
      ..[at + 1] = event.timeStamp.inMicroseconds
      ..[at + 2] = Timeline.now
      ..[at + 3] = switch (event) {
        PointerPanZoomUpdateEvent(:final pan) => (pan.dy * 1000).round(),
        PointerScrollEvent(:final scrollDelta) =>
          (scrollDelta.dy * 1000).round(),
        _ => (event.position.dx * 1000).round(),
      }
      ..[at + 4] = stage;
    _eventAt++;
  }

  void _beating(Timer _) {
    final now = Timeline.now;
    final last = _beat;
    _beat = now;
    if (last == null) {
      return;
    }
    final late = now - last - _heartbeat.inMicroseconds;
    if (late > 4000) {
      final at = (_stallAt % _stalls) * 2;
      _stall
        ..[at] = last
        ..[at + 1] = now - last;
      _stallAt++;
    }
  }

  void _check() {
    if (_writing) {
      return;
    }
    if (!_armed && arm.existsSync()) {
      arm.deleteSync();
      _start();
      return;
    }
    if (_armed && trigger.existsSync()) {
      _stop();
      _writing = true;
      unawaited(_dump().whenComplete(() => _writing = false));
    }
  }

  Iterable<String> _rows(
    Int64List table,
    int count,
    int width,
    int size,
  ) sync* {
    final first = count > size ? count - size : 0;
    for (var row = first; row < count; row++) {
      final at = (row % size) * width;
      yield [for (var col = 0; col < width; col++) table[at + col]].join("\t");
    }
  }

  Future<void> _dump() async {
    await trigger.delete();
    final stamp = DateTime.now().toIso8601String().replaceAll(":", "-");
    final out = StringBuffer()
      ..writeln("# now\t${Timeline.now}")
      ..writeln(
        "# frames: number vsyncStart buildStart buildFinish "
        "rasterStart rasterFinish layerCache",
      )
      ..writeAll(_rows(_frame, _frameAt, 7, _frames).map((row) => "F\t$row\n"))
      ..writeln("# begins: frameTime beganAt scheduledAfter")
      ..writeAll(_rows(_begin, _beginAt, 3, _begins).map((row) => "B\t$row\n"))
      ..writeln(
        "# events: kind osTime handledAt dyOrX*1000 "
        "stage(0 arrived, 1 dispatched)",
      )
      ..writeAll(_rows(_event, _eventAt, 5, _events).map((row) => "E\t$row\n"))
      ..writeln("# stalls: since length")
      ..writeAll(_rows(_stall, _stallAt, 2, _stalls).map((row) => "S\t$row\n"));
    await File(
      "${Platform.environment["HOME"]}/Library/Logs/desk-frames-$stamp.tsv",
    ).writeAsString(out.toString());
  }
}
