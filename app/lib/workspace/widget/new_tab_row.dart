import "dart:async";

import "package:desk/app/press.dart";
import "package:desk/app/ring.dart";
import "package:desk/app/tone.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/keyboard/store/overlays.dart";
import "package:desk/workspace/model/shown.dart";
import "package:desk/workspace/model/tab_move.dart";
import "package:desk/workspace/store/actions.dart";
import "package:desk/workspace/store/tab_actions.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

class NewTabRow extends StatelessWidget {
  const NewTabRow({required this.project, super.key});

  final Project project;

  void _open(BuildContext context) {
    final shown = context
        .state(workspace, listen: false)
        .shownProjects
        .contains(project.id);
    if (!shown) {
      unawaited(context.fire(projectShown, project.id));
    }
    unawaited(context.fire(newTabToggled, project.id));
  }

  void _dropped(BuildContext context, String dragged) {
    if (project.groupOf(dragged) != null) {
      unawaited(context.fire(tabUnsplit, dragged));
    }
    unawaited(context.fire(tabsReordered, (project.id, project.last(dragged))));
  }

  @override
  Widget build(BuildContext context) => DragTarget<String>(
    onWillAcceptWithDetails: (details) => project.tab(details.data) != null,
    onAcceptWithDetails: (details) => _dropped(context, details.data),
    builder: (context, candidates, _) => Press(
      onTap: () => _open(context),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(7)),
      foreground: candidates.isEmpty ? null : Tone.accent.color.inset(7),
      child: Container(
        height: 26,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Row(
          spacing: 8,
          children: [
            SizedBox(
              width: 14,
              child: Text(
                "+",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Tone.faint.color),
              ),
            ),
            Text(
              "New tab",
              style: TextStyle(fontSize: 12, color: Tone.faint.color),
            ),
          ],
        ),
      ),
    ),
  );
}
