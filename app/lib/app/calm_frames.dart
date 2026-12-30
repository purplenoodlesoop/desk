import "dart:async";

import "package:flutter/gestures.dart";
import "package:flutter/scheduler.dart";
import "package:flutter/services.dart";

/// Draws what changes by itself on one beat.
///
/// Each frame draws the whole window anew, however little has changed in it. A
/// word of a reply, a step of a spinner and a second that has passed would
/// each ask for one of their own, in every tab that works, and most of desk's
/// work was that. So such changes wait for the next beat and are drawn
/// together. While the owner's hand is on the mouse, the trackpad or the
/// keyboard, and while something moves on the screen, nothing waits.
mixin CalmFrames on SchedulerBinding, GestureBinding, ServicesBinding {
  static const beat = Duration(milliseconds: 60);

  /// How long after the last touch what follows is still its doing: the echo
  /// of a key in a shell, say.
  static const lively = Duration(milliseconds: 700);

  // Behind the timers that go by the same clock, so that a step is drawn as
  // soon as it is taken.
  static const _behind = Duration(milliseconds: 5);

  Timer? _next;
  var _touched = DateTime.fromMicrosecondsSinceEpoch(0);

  /// The time that the beat goes by.
  DateTime get now => DateTime.now();

  @override
  void initInstances() {
    super.initInstances();
    HardwareKeyboard.instance.addHandler(keyed);
  }

  /// Leaves the key to whoever wants it.
  bool keyed(KeyEvent event) {
    _touched = now;
    return false;
  }

  @override
  void handlePointerEvent(PointerEvent event) {
    _touched = now;
    super.handlePointerEvent(event);
  }

  @override
  void scheduleFrame() {
    final now = this.now;
    if (now.difference(_touched).abs() < lively) {
      _atOnce();
      return;
    }
    if (hasScheduledFrame || _next != null) {
      return;
    }
    final past =
        (now.microsecondsSinceEpoch - _behind.inMicroseconds) %
        beat.inMicroseconds;
    _next = Timer(beat - Duration(microseconds: past), _atOnce);
  }

  /// Something moves, and wants every frame.
  @override
  int scheduleFrameCallback(
    FrameCallback callback, {
    bool rescheduling = false,
    bool scheduleNewFrame = true,
  }) {
    // A ticker has asked for its frame a moment before, by itself.
    if (scheduleNewFrame || _next != null) {
      _atOnce();
    }
    return super.scheduleFrameCallback(
      callback,
      rescheduling: rescheduling,
      scheduleNewFrame: false,
    );
  }

  void _atOnce() {
    _next?.cancel();
    _next = null;
    super.scheduleFrame();
  }
}
