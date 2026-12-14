import "dart:async";

import "package:desk/app/motion.dart";
import "package:flutter/rendering.dart";
import "package:material_ui/material_ui.dart";

class WheelPosition extends ScrollPositionWithSingleContext {
  WheelPosition({
    required super.physics,
    required super.context,
    required this.opensAtEnd,
    super.initialPixels,
    super.keepScrollOffset,
    super.oldPosition,
    super.debugLabel,
  });

  final bool opensAtEnd;
  double? _wheelTarget;

  @override
  bool applyContentDimensions(double minScrollExtent, double maxScrollExtent) {
    if (opensAtEnd && !haveDimensions && pixels != maxScrollExtent) {
      correctPixels(maxScrollExtent);
      return false;
    }
    return super.applyContentDimensions(minScrollExtent, maxScrollExtent);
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
