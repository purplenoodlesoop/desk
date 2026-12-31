import "dart:async";

import "package:desk/app/glyph.dart";
import "package:desk/app/menu.dart";
import "package:desk/app/menu_entry.dart";
import "package:desk/app/tone.dart";
import "package:desk/gen/desk/v1/layout.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/keyboard/model/aim.dart";
import "package:desk/keyboard/model/command.dart";
import "package:desk/keyboard/widget/command_button.dart";
import "package:desk/keyboard/widget/command_entry.dart";
import "package:desk/machine/store/screen.dart";
import "package:desk/machine/widget/machine_set.dart";
import "package:desk/workspace/model/drop_spot.dart";
import "package:desk/workspace/model/kind.dart";
import "package:desk/workspace/model/shown.dart";
import "package:desk/workspace/model/tab_drag.dart";
import "package:desk/workspace/model/tab_move.dart";
import "package:desk/workspace/store/actions.dart";
import "package:desk/workspace/store/renaming.dart";
import "package:desk/workspace/store/tab_actions.dart";
import "package:desk/workspace/store/tab_drop.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:desk/workspace/widget/tab_face.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart" hide Tab;

class TabRow extends StatelessWidget {
  const TabRow({
    required this.project,
    required this.tab,
    required this.focused,
    this.awaiting = false,
    super.key,
  });

  final Project project;
  final Tab tab;
  final bool focused;

  /// Among those that wait for the owner, away from its project: the project
  /// is named, and nothing is put in order here.
  final bool awaiting;

  Spot? _spotAt(BuildContext context, Offset pointer) {
    if (awaiting) {
      return Spot.onto;
    }
    final box = context.findRenderObject();
    if (box is! RenderBox) {
      return null;
    }
    return Spot.at(box.globalToLocal(pointer).dy, box.size.height);
  }

  void _moved(BuildContext context, DragTargetDetails<TabDrag> details) {
    final spot = _spotAt(context, details.offset);
    if (spot != null) {
      context.fire(dropMoved, DropSpot(tab.id, spot));
    }
  }

  /// Dropped onto the row, the tab splits beside this one, from any machine;
  /// above or below, a tab of the same project moves there.
  void _dropped(BuildContext context, DragTargetDetails<TabDrag> details) {
    context.fire(dropLeft, tab.id);
    final dragged = details.data;
    final spot = _spotAt(context, details.offset);
    final here = context.state(screen, listen: false);
    if (spot == null) {
      return;
    }
    if (spot == Spot.onto) {
      unawaited(
        context.fireOnWindow(tabSplit, (
          dragged.leaf,
          here.leaf(project.id, tab.id),
          Edge.EDGE_RIGHT,
        )),
      );
      return;
    }
    if (_ownProject(here, dragged)) {
      context.fire(tabsReordered, (
        project.id,
        project.placed(dragged.tab, tab.id, spot),
      ));
    }
  }

  bool _ownProject(Screen here, TabDrag dragged) =>
      project.tab(dragged.tab) != null &&
      here.leaf(project.id, dragged.tab) == dragged.leaf;

  @override
  Widget build(BuildContext context) {
    final drop = context.state(dropSpot);
    final spot = drop?.tab == tab.id ? drop?.spot : null;
    final away = awaiting ? project : null;
    final face = TabFace(tab: tab, focused: focused, away: away);
    final onScreen = context.state(workspace).shownTabs.contains(tab.id);
    final leaf = context.state(screen).leaf(project.id, tab.id);
    return DragTarget<TabDrag>(
      onWillAcceptWithDetails: (details) => details.data.leaf != leaf,
      onMove: (details) => _moved(context, details),
      onLeave: (_) => context.fire(dropLeft, tab.id),
      onAcceptWithDetails: (details) => _dropped(context, details),
      builder: (context, candidates, _) => Draggable<TabDrag>(
        data: TabDrag(tab: tab.id, leaf: leaf),
        dragAnchorStrategy: pointerDragAnchorStrategy,
        feedback: _Feedback(face: face),
        childWhenDragging: Opacity(opacity: 0.4, child: face),
        child: Menu(
          entries: [
            MenuEntry(
              onPressed: () => context.fire(renameStarted, (
                id: tab.id,
                place: RenamePlace.sidebar,
              )),
              child: const Text("Rename"),
            ),
            if (tab.kind.converses)
              CommandEntry(command: Command.fork, aim: Aim.tab(tab.id)),
            if (onScreen)
              CommandEntry(command: Command.hideTab, aim: Aim.tab(tab.id)),
            CommandEntry(command: Command.closeTab, aim: Aim.tab(tab.id)),
          ],
          builder: (context, menu, _) => TabFace(
            tab: tab,
            focused: focused,
            away: away,
            onScreen: onScreen,
            spot: candidates.isEmpty ? null : spot,
            onTap: () => context.fire(tabRevealed, tab.id),
            onSecondaryTapDown: (details) =>
                menu.open(position: details.localPosition),
            close: CommandButton(
              command: onScreen ? Command.hideTab : Command.closeTab,
              glyph: onScreen ? Glyph.minus : Glyph.close,
              aim: Aim.tab(tab.id),
              small: true,
            ),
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
