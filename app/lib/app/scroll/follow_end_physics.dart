import "dart:math";

import "package:material_ui/material_ui.dart";

class FollowEndPhysics extends ScrollPhysics {
  const FollowEndPhysics({super.parent});

  static const _slack = 1.0;

  @override
  FollowEndPhysics applyTo(ScrollPhysics? ancestor) =>
      FollowEndPhysics(parent: buildParent(ancestor));

  @override
  double adjustPositionForNewDimensions({
    required ScrollMetrics oldPosition,
    required ScrollMetrics newPosition,
    required bool isScrolling,
    required double velocity,
  }) {
    final beyondEnd = oldPosition.pixels - oldPosition.maxScrollExtent;
    return beyondEnd >= -_slack
        ? newPosition.maxScrollExtent + max(0, beyondEnd)
        : super.adjustPositionForNewDimensions(
            oldPosition: oldPosition,
            newPosition: newPosition,
            isScrolling: isScrolling,
            velocity: velocity,
          );
  }
}
