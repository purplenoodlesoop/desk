import "dart:async";

import "package:desk/app/press.dart";
import "package:desk/app/ring.dart";
import "package:desk/app/tone.dart";
import "package:desk/claude/widget/spinner.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/keyboard/model/command.dart";
import "package:desk/keyboard/store/commands.dart";
import "package:desk/link/model/link.dart";
import "package:desk/link/store/link.dart";
import "package:desk/workspace/store/actions.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:desk/workspace/widget/marks.dart";
import "package:desk/workspace/widget/project_list.dart";
import "package:desk/workspace/widget/project_row.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

class Rail extends StatelessWidget {
  const Rail({super.key});

  @override
  Widget build(BuildContext context) {
    final snapshot = context.state(workspace);
    final up = context.state(link) is Up;
    return Column(
      children: [
        const SizedBox(height: 40),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              spacing: 4,
              children: [
                if (up)
                  for (final project in snapshot.projects)
                    RailMark(
                      key: ValueKey(project.id),
                      project: project,
                      look: snapshot.lookOf(project.id),
                    ),
              ],
            ),
          ),
        ),
        Tooltip(
          message: Command.addProject.label,
          child: Press(
            onTap: () => unawaited(context.fire(commanded, Command.addProject)),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(9)),
            child: SizedBox(
              width: 36,
              height: 36,
              child: Center(
                child: Text(
                  "+",
                  style: TextStyle(fontSize: 14, color: Tone.muted.color),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class RailMark extends StatelessWidget {
  const RailMark({required this.project, required this.look, super.key});

  final Project project;
  final RowLook look;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: project.name,
    waitDuration: const Duration(milliseconds: 300),
    preferBelow: false,
    child: Press(
      onTap: () => unawaited(context.fire(projectShown, project.id)),
      decoration: BoxDecoration(
        color: look == RowLook.hidden
            ? Tone.raised.color.withValues(alpha: 0)
            : Tone.raised.color,
        borderRadius: BorderRadius.circular(9),
        boxShadow: look == RowLook.focused
            ? Tone.accent.color.ring()
            : Tone.accent.color.withValues(alpha: 0).ring(),
      ),
      child: SizedBox(
        width: 36,
        height: 34,
        child: Center(
          child: _State(project: project, look: look),
        ),
      ),
    ),
  );
}

class _State extends StatelessWidget {
  const _State({required this.project, required this.look});

  final Project project;
  final RowLook look;

  @override
  Widget build(BuildContext context) {
    if (project.working > 0) {
      return Spinner(color: Tone.accent.color, size: 12);
    }
    if (project.waiting > 0) {
      return const AttentionDot(attention: Attention.ATTENTION_NEEDS_YOU);
    }
    if (project.attention == Attention.ATTENTION_NEEDS_YOU ||
        project.attention == Attention.ATTENTION_UNSEEN) {
      return AttentionDot(attention: project.attention);
    }
    return Container(
      width: 6,
      height: 6,
      decoration: BoxDecoration(
        color: look == RowLook.hidden ? Tone.edge.color : Tone.muted.color,
        borderRadius: BorderRadius.circular(3),
      ),
    );
  }
}
