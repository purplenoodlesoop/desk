import "dart:async";

import "package:desk/app/motion.dart";
import "package:flutter/rendering.dart";
import "package:flutter/scheduler.dart";
import "package:material_ui/material_ui.dart";

class WheelPosition extends ScrollPositionWithSingleContext {
  WheelPosition({
    required super.physics,
    required super.context,
    required this.opensAtEnd,
    this.takeShift,
    super.initialPixels,
    super.keepScrollOffset,
    super.oldPosition,
    super.debugLabel,
  });

  final bool opensAtEnd;

  /// Content added above what is shown since the last layout, once: the view
  /// moves down by as much in the same layout, so what is read stays put.
  final double Function(double pixels)? takeShift;

  double? _wheelTarget;
  double? _followTarget;

  /// Set while content added above is being shifted in: its growth is not
  /// the end growing, so it is never followed.
  var _shifting = false;

  static const _slack = 1.0;
  static const _follow = Duration(milliseconds: 160);

  /// At the bottom and left alone, growth is followed by gliding down to
  /// the new end, so streamed lines slide in instead of the view snapping a
  /// line at a time. Nothing moves under a drag or a glide; once the view
  /// rests at the end again, it follows again.
  @override
  bool applyContentDimensions(double minScrollExtent, double maxScrollExtent) {
    if (opensAtEnd && !haveDimensions && pixels != maxScrollExtent) {
      correctPixels(maxScrollExtent);
      return false;
    }
    final shift = haveDimensions ? (takeShift?.call(pixels) ?? 0) : 0.0;
    if (shift != 0) {
      _shifting = true;
      correctPixels(pixels + shift);
      final wheel = _wheelTarget;
      if (wheel != null) {
        // A wheel glide aims at an offset; it aims as far down again.
        SchedulerBinding.instance.addPostFrameCallback((_) {
          if (_wheelTarget == wheel) {
            _wheelTo(wheel + shift, toEnd: false);
          }
        }, debugLabel: "WheelPosition.shift");
      }
      return false;
    }
    if (_shifting) {
      _shifting = false;
      return super.applyContentDimensions(minScrollExtent, maxScrollExtent);
    }
    final known = hasContentDimensions && haveDimensions;
    final atEnd = known && pixels >= this.maxScrollExtent - _slack;
    // A glide that has reached the end (bouncing off it) is at the bottom.
    final userMoving =
        activity is DragScrollActivity ||
        (activity is BallisticScrollActivity &&
            _followTarget == null &&
            !atEnd);
    final following = known && !userMoving && (atEnd || _followTarget != null);
    final grew = known && maxScrollExtent > this.maxScrollExtent + 0.5;
    final applied = super.applyContentDimensions(
      minScrollExtent,
      maxScrollExtent,
    );
    if (following && grew) {
      _followTo(maxScrollExtent);
    }
    return applied;
  }

  @override
  void beginActivity(ScrollActivity? newActivity) {
    if (newActivity is DragScrollActivity) {
      _followTarget = null;
    }
    super.beginActivity(newActivity);
  }

  void _followTo(double target) {
    if (_followTarget == target) {
      return;
    }
    _followTarget = target;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (_followTarget != target || !hasContentDimensions) {
        return;
      }
      unawaited(
        animateTo(target, duration: _follow, curve: Motion.curve).whenComplete(
          () {
            if (_followTarget == target) {
              _followTarget = null;
            }
          },
        ),
      );
    }, debugLabel: "WheelPosition.follow");
  }

  @override
  void pointerScroll(double delta) {
    if (delta == 0) {
      super.pointerScroll(delta);
      return;
    }
    final wheeling = activity is DrivenScrollActivity ? _wheelTarget : null;
    final from = wheeling ?? pixels;
    final target = (from + delta).clamp(minScrollExtent, maxScrollExtent);
    if (target == from) {
      return;
    }
    updateUserScrollDirection(
      delta > 0 ? ScrollDirection.reverse : ScrollDirection.forward,
    );
    _wheelTo(target, toEnd: target >= maxScrollExtent);
  }

  void _wheelTo(double target, {required bool toEnd}) {
    _wheelTarget = target;
    unawaited(
      animateTo(
        target,
        duration: Motion.wheel.duration,
        curve: Motion.curve,
      ).whenComplete(() {
        if (_wheelTarget != target) {
          return;
        }
        _wheelTarget = null;
        if (toEnd &&
            activity is IdleScrollActivity &&
            pixels < maxScrollExtent) {
          _wheelTo(maxScrollExtent, toEnd: true);
        }
      }),
    );
  }
}
