import "dart:async";

import "package:desk/app/menu_entry.dart";
import "package:desk/app/press.dart";
import "package:desk/app/ring.dart";
import "package:desk/app/tone.dart";
import "package:desk/gen/desk/v1/layout.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/workspace/model/folding.dart";
import "package:desk/workspace/model/project_drag.dart";
import "package:desk/workspace/store/actions.dart";
import "package:desk/workspace/store/renaming.dart";
import "package:desk/workspace/widget/counts.dart";
import "package:desk/workspace/widget/disclosure.dart";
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

  void _place(BuildContext context, Edge edge) => unawaited(
    context.fire(
      projectPlaced,
      OpenCardRequest(edge: edge, projectId: project.id),
    ),
  );

  @override
  Widget build(BuildContext context) => DragTarget<ProjectDrag>(
    onWillAcceptWithDetails: (details) => details.data.id != project.id,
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
      child: MenuAnchor(
        menuChildren: [
          MenuEntry(
            onPressed: () => _place(context, Edge.EDGE_RIGHT),
            child: const Text("Open to the right"),
          ),
          MenuEntry(
            onPressed: () => _place(context, Edge.EDGE_BELOW),
            child: const Text("Open below"),
          ),
          MenuEntry(
            onPressed: () => unawaited(context.fire(renameStarted, project.id)),
            child: const Text("Rename"),
          ),
          MenuEntry(
            onPressed: () =>
                unawaited(context.fire(projectRemoved, project.id)),
            child: const Text("Remove"),
          ),
        ],
        builder: (context, menu, _) => _Face(
          project: project,
          look: look,
          listed: listed,
          dropping: candidates.isNotEmpty,
          onTap: () => unawaited(context.fire(projectShown, project.id)),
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
    ),
  );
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
  });

  final Project project;
  final RowLook look;
  final bool listed;
  final bool dropping;
  final VoidCallback? onTap;
  final VoidCallback? onFold;
  final GestureTapDownCallback? onSecondaryTapDown;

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
    final editing = context.state(renaming) == project.id;
    return Press(
      onTap: onTap,
      onSecondaryTapDown: onSecondaryTapDown,
      decoration: BoxDecoration(
        color: look == RowLook.hidden
            ? Tone.raised.color.withValues(alpha: 0)
            : Tone.raised.color,
        borderRadius: BorderRadius.circular(9),
        boxShadow: look == RowLook.focused
            ? Tone.accent.color.ring()
            : Tone.accent.color.withValues(alpha: 0).ring(),
      ),
      foreground: dropping ? Tone.accent.color.inset(9) : null,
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
                  : Text(
                      project.name,
                      style: style,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
            ),
            ProjectCounts(project: project),
          ],
        ),
      ),
    );
  }
}
