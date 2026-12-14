import "dart:async";
import "dart:math";

import "package:desk/app/motion.dart";
import "package:desk/app/scroll/handoff.dart";
import "package:flutter/rendering.dart";
import "package:flutter/scheduler.dart";
import "package:material_ui/material_ui.dart";

class SmoothPosition extends ScrollPositionWithSingleContext {
  SmoothPosition({
    required super.physics,
    required super.context,
    required this.sticks,
    super.initialPixels,
    super.keepScrollOffset,
    super.oldPosition,
    super.debugLabel,
  });

  final bool sticks;
  var _following = true;
  double above = 0;
  double? _wheelTarget;
  double? _glideTarget;
  var _drifted = false;
  var _userDriven = false;
  var _gone = false;
  Ticker? _pacer;
  var _pending = 0.0;
  var _paced = Duration.zero;
  var _frame = 1 / 120;

  static const _settle = 0.024;

  bool get atEnd => pixels >= maxScrollExtent - 4;

  bool get _touched =>
      activity is DragScrollActivity || activity is BallisticScrollActivity;

  @override
  void pointerScroll(double delta) {
    if (delta == 0) {
      super.pointerScroll(delta);
      return;
    }
    final wheeling = activity is DrivenScrollActivity ? _wheelTarget : null;
    final target = ((wheeling ?? pixels) + delta).clamp(
      minScrollExtent,
      maxScrollExtent,
    );
    if (target == (wheeling ?? pixels)) {
      return;
    }
    _wheelTarget = target;
    _glideTarget = null;
    _userDriven = true;
    _following = target >= maxScrollExtent - 4;
    unawaited(
      animateTo(
        target,
        duration: Motion.wheel.duration,
        curve: Motion.curve,
      ).whenComplete(() {
        if (_wheelTarget == target) {
          _wheelTarget = null;
        }
      }),
    );
    updateUserScrollDirection(
      delta > 0 ? ScrollDirection.reverse : ScrollDirection.forward,
    );
  }

  @override
  void applyUserOffset(double delta) {
    if (activity is! DragScrollActivity) {
      _applyNow(delta);
      return;
    }
    _pending += delta;
    final pacer = _pacer ??= context.vsync.createTicker(_pace);
    if (!pacer.isActive) {
      _paced = Duration.zero;
      pacer.start();
    }
  }

  void _pace(Duration elapsed) {
    final seconds = (elapsed - _paced).inMicroseconds / 1e6;
    _paced = elapsed;
    if (seconds > 0) {
      _frame = seconds.clamp(1 / 240, 1 / 50);
    }
    if (_pending.abs() < 0.01) {
      _flush();
      _pacer?.stop();
      return;
    }
    final share = 1 - exp(-(seconds <= 0 ? _frame : seconds) / _settle);
    final step = _pending * share;
    _pending -= step;
    _applyNow(step);
  }

  void _flush() {
    if (_pending != 0) {
      final rest = _pending;
      _pending = 0;
      _applyNow(rest);
    }
  }

  void _applyNow(double delta) {
    super.applyUserOffset(delta);
    _userDriven = true;
    _glideTarget = null;
    _following = atEnd;
  }

  @override
  void goBallistic(double velocity) {
    final released = activity is DragScrollActivity;
    final lag = -_pending;
    _pending = 0;
    _pacer?.stop();
    if (!released || !hasPixels) {
      super.goBallistic(velocity);
      return;
    }
    final finger = pixels + lag;
    final glide = physics.createBallisticSimulation(
      copyWith(pixels: finger),
      velocity,
    );
    if (glide == null && lag.abs() < 0.5) {
      super.goBallistic(velocity);
      return;
    }
    beginActivity(
      BallisticScrollActivity(
        this,
        Handoff(
          glide: glide ?? Still(finger),
          lag: lag,
          settle: _settle,
          ahead: _frame,
        ),
        context.vsync,
        shouldIgnorePointer,
      ),
    );
  }

  @override
  void didEndScroll() {
    super.didEndScroll();
    if (_userDriven) {
      _following = atEnd;
    }
    _userDriven = false;
  }

  void grew(double delta, double? offset) {
    if (!sticks || _following || !hasPixels || !hasViewportDimension) {
      return;
    }
    if (offset != null && offset >= viewportDimension - pixels) {
      return;
    }
    correctBy(-delta);
    _drifted = true;
  }

  @override
  bool correctForNewDimensions(
    ScrollMetrics oldPosition,
    ScrollMetrics newPosition,
  ) {
    if (_drifted) {
      _drifted = false;
      return false;
    }
    return super.correctForNewDimensions(oldPosition, newPosition);
  }

  @override
  bool applyContentDimensions(double minScrollExtent, double maxScrollExtent) {
    if (!sticks || !hasViewportDimension) {
      return super.applyContentDimensions(minScrollExtent, maxScrollExtent);
    }
    final top = viewportDimension - above;
    final end = max(maxScrollExtent, top);
    final jump =
        _following &&
        !_touched &&
        (!haveDimensions || end - pixels > viewportDimension) &&
        (end - pixels).abs() > 0.5;
    if (jump) {
      correctPixels(end);
    }
    final settled = super.applyContentDimensions(top, end);
    if (jump || !settled) {
      return false;
    }
    if (_following && !_touched) {
      _glide(end);
    }
    return true;
  }

  void _glide(double end) {
    if ((end - pixels).abs() < 0.5 || _glideTarget == end) {
      return;
    }
    _glideTarget = end;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (_glideTarget != end) {
        return;
      }
      if (_gone || !_following || _touched) {
        _glideTarget = null;
        return;
      }
      unawaited(
        animateTo(
          end,
          duration: Motion.wheel.duration,
          curve: Motion.curve,
        ).whenComplete(() {
          if (_glideTarget == end) {
            _glideTarget = null;
          }
        }),
      );
    });
  }

  @override
  void dispose() {
    _gone = true;
    _pacer?.dispose();
    super.dispose();
  }
}
