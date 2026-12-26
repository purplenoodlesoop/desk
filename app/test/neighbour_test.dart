import "dart:math";

import "package:desk/gen/desk/v1/layout.pb.dart" as layout;
import "package:desk/workspace/model/geometry.dart";
import "package:desk/workspace/model/neighbour.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";

extension on Random {
  layout.Split tree(int depth, List<int> next) {
    if (depth == 0 || nextInt(3) == 0) {
      next[0] += 1;
      return layout.Split(node: .leaf("tab-${next[0]}"));
    }
    return layout.Split(
      node: .branch(
        layout.Branch(
          id: "branch-$depth-${next[0]}",
          axis: nextBool() ? layout.Axis.AXIS_ROW : layout.Axis.AXIS_COLUMN,
          ratio: 0.15 + nextDouble() * 0.7,
          first: tree(depth - 1, next),
          second: tree(depth - 1, next),
        ),
      ),
    );
  }
}

extension on Rect {
  double gap(Rect other, AxisDirection direction) => switch (direction) {
    AxisDirection.right => other.left - right,
    AxisDirection.left => left - other.right,
    AxisDirection.down => other.top - bottom,
    AxisDirection.up => top - other.bottom,
  };

  double overlap(Rect other, AxisDirection direction) => switch (direction) {
    AxisDirection.left ||
    AxisDirection.right => min(bottom, other.bottom) - max(top, other.top),
    AxisDirection.up ||
    AxisDirection.down => min(right, other.right) - max(left, other.left),
  };
}

void main() {
  test("the split trees tile the window exactly", () {
    for (var seed = 0; seed < 300; seed++) {
      final rects = Random(seed)
          .tree(5, [0])
          .placed(const Rect.fromLTWH(0, 0, 1600, 900));
      final area = rects.values.fold<double>(
        0,
        (sum, rect) => sum + rect.width * rect.height,
      );
      expect(area, closeTo(1600 * 900, 0.01), reason: "seed $seed");
    }
  });

  test(
    "the neighbour lies that way, faces the tab, and none faces it closer",
    () {
      for (var seed = 0; seed < 300; seed++) {
        final rects = Random(seed)
            .tree(5, [0])
            .placed(const Rect.fromLTWH(0, 0, 1600, 900));
        for (final from in rects.keys) {
          final origin = rects[from] ?? Rect.zero;
          for (final direction in AxisDirection.values) {
            final facing = rects.entries.where(
              (e) =>
                  e.key != from &&
                  origin.gap(e.value, direction) >= -0.5 &&
                  origin.overlap(e.value, direction) > 0,
            );
            final found = rects.neighbour(from, direction);
            if (facing.isEmpty) {
              continue;
            }
            expect(found, isNotNull, reason: "seed $seed");
            final target = rects[found ?? ""] ?? Rect.zero;
            expect(origin.gap(target, direction), greaterThanOrEqualTo(-0.5));
            expect(origin.overlap(target, direction), greaterThan(0));
            final nearest = facing
                .map((e) => origin.gap(e.value, direction))
                .reduce(min);
            expect(
              origin.gap(target, direction),
              closeTo(nearest, 0.01),
              reason: "seed $seed",
            );
          }
        }
      }
    },
  );
}
