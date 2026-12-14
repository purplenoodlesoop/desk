import "dart:async";

import "package:desk/app/menu_entry.dart";
import "package:desk/app/press.dart";
import "package:desk/app/ring.dart";
import "package:desk/app/tone.dart";
import "package:desk/claude/store/refused.dart";
import "package:desk/claude/widget/subagent_count.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/workspace/model/shown.dart";
import "package:desk/workspace/model/tree.dart";
import "package:desk/workspace/store/renaming.dart";
import "package:desk/workspace/store/tab_actions.dart";
import "package:desk/workspace/widget/marks.dart";
import "package:desk/workspace/widget/rename_field.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart" hide Tab;

class Pill extends StatelessWidget {
  const Pill({
    required this.project,
    required this.tab,
    required this.grouped,
    required this.cardFocused,
    super.key,
  });

  final Project project;
  final Tab tab;
  final bool grouped;
  final bool cardFocused;

  void _droppedOn(BuildContext context, String dragged) {
    if (dragged == tab.id) {
      return;
    }
    final draggedGroup = project.groupOf(dragged);
    if (draggedGroup != null && !draggedGroup.holds(tab.id)) {
      unawaited(context.fire(tabUnsplit, dragged));
    }
    final order = project.tabs
        .map((t) => t.id)
        .where((id) => id != dragged)
        .toIList();
    final at = order.indexOf(tab.id);
    unawaited(
      context.fire(tabsReordered, (project.id, order.insert(at, dragged))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final look = tab.id != project.focusedTab
        ? PillLook.idle
        : (cardFocused ? PillLook.focused : PillLook.selected);
    final refused = context.state(refusedTabs).contains(tab.id);
    final editing = context.state(renaming) == tab.id;
    final face = _Face(
      tab: tab,
      grouped: grouped,
      look: look,
      refused: refused,
      renaming: editing,
    );
    return DragTarget<String>(
      onWillAcceptWithDetails: (details) =>
          details.data != tab.id && project.tab(details.data) != null,
      onAcceptWithDetails: (details) => _droppedOn(context, details.data),
      builder: (context, candidates, _) => Draggable<String>(
        data: tab.id,
        feedback: Opacity(opacity: 0.85, child: face),
        childWhenDragging: Opacity(opacity: 0.4, child: face),
        child: MenuAnchor(
          menuChildren: [
            MenuEntry(
              onPressed: () => unawaited(context.fire(renameStarted, tab.id)),
              child: const Text("Rename"),
            ),
            if (grouped)
              MenuEntry(
                onPressed: () => unawaited(context.fire(tabUnsplit, tab.id)),
                child: const Text("Unsplit"),
              ),
            MenuEntry(
              onPressed: () => unawaited(context.fire(tabClosed, tab.id)),
              child: const Text("Close"),
            ),
          ],
          builder: (context, menu, child) => _Face(
            tab: tab,
            grouped: grouped,
            look: look,
            refused: refused,
            renaming: editing,
            dropping: candidates.isNotEmpty,
            onTap: () => unawaited(context.fire(tabFocused, tab.id)),
            onSecondaryTapDown: (details) =>
                menu.open(position: details.localPosition),
          ),
        ),
      ),
    );
  }
}

enum PillLook { idle, selected, focused }

class _Face extends StatelessWidget {
  const _Face({
    required this.tab,
    required this.grouped,
    required this.look,
    required this.refused,
    required this.renaming,
    this.dropping = false,
    this.onTap,
    this.onSecondaryTapDown,
  });

  final Tab tab;
  final bool grouped;
  final PillLook look;
  final bool refused;
  final bool renaming;
  final bool dropping;
  final VoidCallback? onTap;
  final GestureTapDownCallback? onSecondaryTapDown;

  @override
  Widget build(BuildContext context) {
    final background = switch (look) {
      PillLook.focused => Tone.accentWash.color,
      PillLook.selected => grouped ? Tone.box.color : Tone.pill.color,
      PillLook.idle => grouped ? Tone.box.color : Tone.well.color,
    };
    final textColor = grouped || look != PillLook.idle
        ? Tone.bright.color
        : Tone.soft.color;
    final waiting =
        tab.attention == Attention.ATTENTION_NEEDS_YOU ||
        tab.activity == Activity.ACTIVITY_WAITING;
    final claude = tab.kind != TabKind.TAB_KIND_SHELL;
    final mark = refused
        ? Tone.red.color
        : (waiting
              ? Tone.amber.color
              : (claude ? Tone.accent.color : Tone.muted.color));
    final style = TextStyle(fontSize: 12.5, color: textColor);
    final radius = BorderRadius.circular(grouped ? 7 : 8);
    return Press(
      onTap: onTap,
      onSecondaryTapDown: onSecondaryTapDown,
      decoration: BoxDecoration(color: background, borderRadius: radius),
      foreground: dropping ? Tone.accent.color.inset(grouped ? 7 : 8) : null,
      child: Container(
        height: grouped ? 26 : 32,
        padding: EdgeInsets.symmetric(horizontal: grouped ? 10 : 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: grouped ? 7 : 8,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                KindMark(
                  kind: tab.kind,
                  color: mark,
                  spinning:
                      claude &&
                      !refused &&
                      !waiting &&
                      tab.activity == Activity.ACTIVITY_WORKING,
                ),
                if (claude) SubagentCount(tab: tab.id),
              ],
            ),
            if (renaming)
              IntrinsicWidth(
                child: RenameField(
                  name: tab.name,
                  style: style,
                  onRenamed: (name) =>
                      unawaited(context.fire(tabRenamed, (tab.id, name))),
                ),
              )
            else
              Text(tab.name, style: style),
            if (tab.attention == Attention.ATTENTION_UNSEEN)
              const AttentionDot(
                attention: Attention.ATTENTION_UNSEEN,
                size: 6,
              ),
          ],
        ),
      ),
    );
  }
}
