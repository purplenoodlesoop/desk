import "dart:ui";

import "package:desk/gen/desk/v1/layout.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/workspace/model/shown.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

extension Geometry on WorkspaceSnapshot {
  IMap<String, Rect> tabRects(Size window) {
    final cards = shownCards;
    if (cards == null) {
      return const IMapConst({});
    }
    return cards
        .placed(Offset.zero & window)
        .entries
        .expand((card) {
          final split = project(card.key)?.shown;
          return split == null
              ? const <MapEntry<String, Rect>>[]
              : split.placed(card.value).entries;
        })
        .fold(
          const IMapConst<String, Rect>({}),
          (rects, entry) => rects.add(entry.key, entry.value),
        );
  }
}

extension Placed on Split {
  IMap<String, Rect> placed(Rect area) => switch (whichNode()) {
    Split_Node.leaf => IMap({leaf: area}),
    Split_Node.branch =>
      branch.first
          .placed(branch.firstArea(area))
          .addAll(branch.second.placed(branch.secondArea(area))),
    Split_Node.notSet => const IMapConst({}),
  };
}

extension Halves on Branch {
  double get share => ratio <= 0 || ratio >= 1 ? 0.5 : ratio;

  Rect firstArea(Rect area) => axis == Axis.AXIS_COLUMN
      ? Rect.fromLTWH(area.left, area.top, area.width, area.height * share)
      : Rect.fromLTWH(area.left, area.top, area.width * share, area.height);

  Rect secondArea(Rect area) => axis == Axis.AXIS_COLUMN
      ? Rect.fromLTRB(
          area.left,
          area.top + area.height * share,
          area.right,
          area.bottom,
        )
      : Rect.fromLTRB(
          area.left + area.width * share,
          area.top,
          area.right,
          area.bottom,
        );
}
