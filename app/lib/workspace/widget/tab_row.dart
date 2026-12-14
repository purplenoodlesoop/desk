import "dart:async";

import "package:desk/app/menu_entry.dart";
import "package:desk/app/tone.dart";
import "package:desk/gen/desk/v1/layout.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/workspace/model/drop_spot.dart";
import "package:desk/workspace/model/shown.dart";
import "package:desk/workspace/model/tab_move.dart";
import "package:desk/workspace/store/actions.dart";
import "package:desk/workspace/store/renaming.dart";
import "package:desk/workspace/store/tab_actions.dart";
import "package:desk/workspace/store/tab_drop.dart";
import "package:desk/workspace/widget/tab_face.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart" hide Tab;

class TabRow extends StatelessWidget {
  const TabRow({
    required this.project,
    required this.tab,
    required this.focused,
    super.key,
  });

  final Project project;
  final Tab tab;
  final bool focused;

  Spot? _spotAt(BuildContext context, Offset pointer) {
    final box = context.findRenderObject();
    if (box is! RenderBox) {
      return null;
    }
    return Spot.at(box.globalToLocal(pointer).dy, box.size.height);
  }

  void _moved(BuildContext context, DragTargetDetails<String> details) {
    final spot = _spotAt(context, details.offset);
    if (spot != null) {
      unawaited(context.fire(dropMoved, DropSpot(tab.id, spot)));
    }
  }

  void _dropped(BuildContext context, DragTargetDetails<String> details) {
    unawaited(context.fire(dropLeft, tab.id));
    final dragged = details.data;
    final spot = _spotAt(context, details.offset);
    if (spot == null) {
      return;
    }
    final together = project.together(dragged, tab.id);
    if (spot == Spot.onto) {
      if (!together) {
        unawaited(context.fire(tabSplit, (dragged, tab.id, Edge.EDGE_RIGHT)));
      }
      return;
    }
    if (project.groupOf(dragged) != null && !together) {
      unawaited(context.fire(tabUnsplit, dragged));
    }
    unawaited(
      context.fire(tabsReordered, (
        project.id,
        project.placed(dragged, tab.id, spot),
      )),
    );
  }

  @override
  Widget build(BuildContext context) {
    final drop = context.state(dropSpot);
    final spot = drop?.tab == tab.id ? drop?.spot : null;
    final face = TabFace(tab: tab, focused: focused);
    return DragTarget<String>(
      onWillAcceptWithDetails: (details) =>
          details.data != tab.id && project.tab(details.data) != null,
      onMove: (details) => _moved(context, details),
      onLeave: (_) => unawaited(context.fire(dropLeft, tab.id)),
      onAcceptWithDetails: (details) => _dropped(context, details),
      builder: (context, candidates, _) => Draggable<String>(
        data: tab.id,
        dragAnchorStrategy: pointerDragAnchorStrategy,
        feedback: _Feedback(face: face),
        childWhenDragging: Opacity(opacity: 0.4, child: face),
        child: MenuAnchor(
          menuChildren: [
            MenuEntry(
              onPressed: () => unawaited(context.fire(renameStarted, tab.id)),
              child: const Text("Rename"),
            ),
            if (project.groupOf(tab.id) != null)
              MenuEntry(
                onPressed: () => unawaited(context.fire(tabUnsplit, tab.id)),
                child: const Text("Unsplit"),
              ),
            MenuEntry(
              onPressed: () => unawaited(context.fire(tabClosed, tab.id)),
              child: const Text("Close"),
            ),
          ],
          builder: (context, menu, _) => TabFace(
            tab: tab,
            focused: focused,
            spot: candidates.isEmpty ? null : spot,
            onTap: () => unawaited(context.fire(tabRevealed, tab.id)),
            onSecondaryTapDown: (details) =>
                menu.open(position: details.localPosition),
          ),
        ),
      ),
    );
  }
}

class _Feedback extends StatelessWidget {
  const _Feedback({required this.face});

  final Widget face;

  @override
  Widget build(BuildContext context) => Transform.translate(
    offset: const Offset(-24, -14),
    child: SizedBox(
      width: 160,
      child: Opacity(
        opacity: 0.9,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Tone.pill.color,
            borderRadius: BorderRadius.circular(7),
          ),
          child: face,
        ),
      ),
    ),
  );
}
