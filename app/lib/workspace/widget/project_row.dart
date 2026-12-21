import "dart:async";

import "package:desk/app/double_click.dart";
import "package:desk/app/emoji.dart";
import "package:desk/app/glyph.dart";
import "package:desk/app/hover.dart";
import "package:desk/app/menu.dart";
import "package:desk/app/menu_button.dart";
import "package:desk/app/menu_entry.dart";
import "package:desk/app/press.dart";
import "package:desk/app/ring.dart";
import "package:desk/app/tone.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/keyboard/model/aim.dart";
import "package:desk/keyboard/model/command.dart";
import "package:desk/keyboard/model/hint.dart";
import "package:desk/keyboard/widget/tip.dart";
import "package:desk/workspace/model/folding.dart";
import "package:desk/workspace/model/project_drag.dart";
import "package:desk/workspace/store/actions.dart";
import "package:desk/workspace/store/renaming.dart";
import "package:desk/workspace/widget/counts.dart";
import "package:desk/workspace/widget/disclosure.dart";
import "package:desk/workspace/widget/new_tab_menu.dart";
import "package:desk/workspace/widget/rename_field.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

enum RowLook { focused, shown, hidden }

class ProjectRow extends StatelessWidget {
  const ProjectRow({
    required this.project,
    required this.look,
    required this.order,
    required this.listed,
    super.key,
  });

  final Project project;
  final RowLook look;
  final IList<String> order;
  final bool listed;

  void _droppedOn(BuildContext context, String dragged) {
    final rest = order.remove(dragged);
    unawaited(
      context.fire(
        projectsReordered,
        rest.insert(rest.indexOf(project.id), dragged),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final aim = Aim.project(project.id);
    final entries = [
      if (look != RowLook.hidden) ...[
        MenuEntry(
          onPressed: () => unawaited(context.fire(projectHidden, project.id)),
          child: const Text("Hide all"),
        ),
        const MenuRule(),
      ],
      MenuEntry(
        onPressed: () => unawaited(
          context.fire(renameStarted, (
            id: project.id,
            place: RenamePlace.sidebar,
          )),
        ),
        child: const Text("Rename"),
      ),
      MenuEntry(
        onPressed: () => unawaited(context.fire(projectRemoved, project.id)),
        child: const Text("Remove"),
      ),
    ];
    return DragTarget<ProjectDrag>(
      onWillAcceptWithDetails: (details) =>
          details.data.id != project.id && order.contains(details.data.id),
      onAcceptWithDetails: (details) => _droppedOn(context, details.data.id),
      builder: (context, candidates, _) => Draggable<ProjectDrag>(
        data: ProjectDrag(project.id),
        feedback: SizedBox(
          width: 156,
          child: Opacity(
            opacity: 0.85,
            child: _Face(project: project, look: RowLook.shown, listed: listed),
          ),
        ),
        childWhenDragging: Opacity(
          opacity: 0.4,
          child: _Face(project: project, look: look, listed: listed),
        ),
        child: Hover(
          builder: (context, hovered) => Stack(
            children: [
              Menu(
                entries: entries,
                builder: (context, menu, _) => _Face(
                  project: project,
                  look: look,
                  listed: listed,
                  hovered: hovered,
                  reserve: true,
                  dropping: candidates.isNotEmpty,
                  onTap: () =>
                      unawaited(context.fire(projectShown, project.id)),
                  onFold: () => unawaited(
                    context.fire(projectFolded, (
                      project.id,
                      project.flipped(shown: look != RowLook.hidden),
                    )),
                  ),
                  onSecondaryTapDown: (details) =>
                      menu.open(position: details.localPosition),
                ),
              ),
              Positioned(
                top: 0,
                bottom: 0,
                right: 5,
                child: Reveal(
                  shown: hovered,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      NewTabMenu(aim: aim, alone: true),
                      MenuButton(glyph: Glyph.more, entries: entries),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Face extends StatelessWidget {
  const _Face({
    required this.project,
    required this.look,
    required this.listed,
    this.dropping = false,
    this.onTap,
    this.onFold,
    this.onSecondaryTapDown,
    this.hovered = false,
    this.reserve = false,
  });

  final Project project;
  final RowLook look;
  final bool listed;
  final bool dropping;
  final VoidCallback? onTap;
  final VoidCallback? onFold;
  final GestureTapDownCallback? onSecondaryTapDown;
  final bool hovered;
  final bool reserve;

  static const _steps = IListConst([
    Hint.command(Command.previousProject),
    Hint.command(Command.nextProject),
  ]);

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: 13,
      fontWeight: look == RowLook.focused ? FontWeight.w600 : FontWeight.w500,
      color: switch (look) {
        RowLook.focused => Tone.bright.color,
        RowLook.shown => Tone.text.color,
        RowLook.hidden => Tone.muted.color,
      },
    );
    final editing =
        context.state(renaming) == (id: project.id, place: RenamePlace.sidebar);
    return Tip(
      hints: _steps,
      child: Press(
        onTap: onTap,
        onSecondaryTapDown: onSecondaryTapDown,
        decoration: BoxDecoration(
          color: look == RowLook.hidden
              ? Tone.raised.color.withValues(alpha: 0)
              : Tone.raised.color,
          borderRadius: BorderRadius.circular(9),
        ),
        foreground: Tone.accent.color
            .withValues(alpha: look == RowLook.focused || dropping ? 1 : 0)
            .inset(9, dropping ? 2 : 1),
        child: Container(
          height: 34,
          padding: const EdgeInsets.only(left: 6, right: 10),
          child: Row(
            spacing: 6,
            children: [
              Disclosure(open: listed, onTap: onFold),
              Expanded(
                child: editing
                    ? RenameField(
                        name: project.name,
                        style: style,
                        onRenamed: (name) => unawaited(
                          context.fire(projectRenamed, (project.id, name)),
                        ),
                      )
                    : DoubleClick(
                        onDoubleClick: () => unawaited(
                          context.fire(renameStarted, (
                            id: project.id,
                            place: RenamePlace.sidebar,
                          )),
                        ),
                        child: Text.rich(
                          emojiSpan(project.name),
                          style: style,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
              ),
              Stack(
                alignment: Alignment.centerRight,
                children: [
                  Reveal(
                    shown: !hovered,
                    child: ProjectCounts(project: project),
                  ),
                  if (reserve)
                    const SizedBox(width: 2 * GlyphButton.extent - 5),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
