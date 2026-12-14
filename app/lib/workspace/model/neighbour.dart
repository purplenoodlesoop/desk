import "dart:math";
import "dart:ui";

import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:material_ui/material_ui.dart" show AxisDirection;

extension Neighbour on IMap<String, Rect> {
  String? neighbour(String from, AxisDirection direction) {
    final origin = this[from];
    if (origin == null) {
      return null;
    }
    final ahead = entries
        .where((entry) => entry.key != from)
        .map((entry) => (id: entry.key, rect: entry.value))
        .where((c) => origin.gapTo(c.rect, direction) >= -_slack)
        .toIList()
        .sort((a, b) {
          final overlap = origin
              .overlapWith(b.rect, direction)
              .compareTo(origin.overlapWith(a.rect, direction));
          final facing = (origin.overlapWith(a.rect, direction) > 0 ? 0 : 1)
              .compareTo(origin.overlapWith(b.rect, direction) > 0 ? 0 : 1);
          final gap = origin
              .gapTo(a.rect, direction)
              .compareTo(origin.gapTo(b.rect, direction));
          return facing != 0 ? facing : (gap != 0 ? gap : overlap);
        });
    return ahead.isEmpty ? null : ahead.first.id;
  }

  static const _slack = 0.5;
}

extension on Rect {
  double gapTo(Rect other, AxisDirection direction) => switch (direction) {
    AxisDirection.right => other.left - right,
    AxisDirection.left => left - other.right,
    AxisDirection.down => other.top - bottom,
    AxisDirection.up => top - other.bottom,
  };

  double overlapWith(Rect other, AxisDirection direction) =>
      switch (direction) {
        AxisDirection.left ||
        AxisDirection.right => min(bottom, other.bottom) - max(top, other.top),
        AxisDirection.up ||
        AxisDirection.down => min(right, other.right) - max(left, other.left),
      };
}
