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
      // A gesture keeps moving between events (each frame shows its path
      // averaged over a window), so it is sampled every frame until it ends,
      // not only while an event is queued.
      if (_tracks.isNotEmpty) {
        _sampleNextFrame();
      }
    }, debugLabel: "PanResampling.sample");
  }
}

/// Keeps frames coming for about a second after anything asks for one.
///
/// Flutter's macOS engine stops its display link on any tick that finds no
/// frame waiting, and the next request has to restart it; restarts take
/// 5–70 ms on the owner's MacBook, and while that is slow everything that
/// asks for frames intermittently stutters. Keeping the link running through
/// activity removes the restarts; at rest it stops as before.
mixin FrameKeepAlive on SchedulerBinding {
  static const ticks = 120;

  var _left = 0;
  var _own = false;

  @override
  void scheduleFrame() {
    if (!_own) {
      _left = ticks;
    }
    super.scheduleFrame();
  }

  @override
  void handleDrawFrame() {
    super.handleDrawFrame();
    if (_left > 0) {
      _left--;
      _own = true;
      scheduleFrame();
      _own = false;
    }
  }
}

class DeskBinding extends WidgetsFlutterBinding
    with PanResampling, FrameKeepAlive {}
