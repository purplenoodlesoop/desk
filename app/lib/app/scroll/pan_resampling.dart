import "package:desk/app/frame_record.dart";
import "package:desk/app/scroll/pan_track.dart";
import "package:flutter/gestures.dart";
import "package:flutter/scheduler.dart";
import "package:flutter/widgets.dart";

mixin PanResampling on GestureBinding, SchedulerBinding {
  static const panSamplingOffset = Duration(milliseconds: -16);

  final Map<int, PanTrack> _tracks = {};
  var _frameAt = Duration.zero;
  var _sinceFrame = Stopwatch();
  var _sampling = false;

  @override
  void handleBeginFrame(Duration? rawTimeStamp) {
    _sinceFrame = samplingClock.stopwatch()..start();
    super.handleBeginFrame(rawTimeStamp);
    _frameAt = currentSystemFrameTimeStamp;
  }

  @override
  void handlePointerEvent(PointerEvent event) {
    FrameRecord.instance.arrived(event);
    if (event is! PointerPanZoomStartEvent &&
        event is! PointerPanZoomUpdateEvent &&
        event is! PointerPanZoomEndEvent) {
      super.handlePointerEvent(event);
      return;
    }
    _tracks
        .putIfAbsent(event.device, PanTrack.new)
        .receive(event, _frameAt + _sinceFrame.elapsed);
    _sampleNextFrame();
  }

  void _sampleNextFrame() {
    if (_sampling) {
      return;
    }
    _sampling = true;
    scheduleFrame();
    addPostFrameCallback((_) {
      _sampling = false;
      for (final track in _tracks.values) {
        track.sample(
          currentSystemFrameTimeStamp + panSamplingOffset,
          super.handlePointerEvent,
        );
      }
      _tracks.removeWhere((_, track) => track.done);
      if (_tracks.values.any((track) => track.waiting)) {
        _sampleNextFrame();
      }
    }, debugLabel: "PanResampling.sample");
  }
}

class DeskBinding extends WidgetsFlutterBinding with PanResampling {}
