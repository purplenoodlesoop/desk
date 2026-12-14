import "dart:async";

import "package:auto_route/auto_route.dart";
import "package:desk/app/press.dart";
import "package:desk/app/ring.dart";
import "package:desk/app/router.gr.dart";
import "package:desk/app/scroll/smooth_scroll.dart";
import "package:desk/app/tone.dart";
import "package:desk/app/when.dart";
import "package:desk/keyboard/model/command.dart";
import "package:desk/keyboard/store/commands.dart";
import "package:desk/link/model/link.dart";
import "package:desk/link/store/calls.dart";
import "package:desk/link/store/link.dart";
import "package:desk/status/store/status.dart";
import "package:desk/status/widget/usage_card.dart";
import "package:desk/update/widget/relaunch.dart";
import "package:desk/workspace/model/project_drag.dart";
import "package:desk/workspace/model/shown.dart";
import "package:desk/workspace/store/actions.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:desk/workspace/widget/project_row.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

class Sidebar extends StatelessWidget {
  const Sidebar({super.key});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 180,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 28),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 8),
          child: Text(
            "PROJECTS",
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.1,
              color: Tone.quiet.color,
            ),
          ),
        ),
        const Expanded(child: _Projects()),
        const _AddProject(),
        const _SignInReminder(),
        const RelaunchNotice(),
        const _FaultLine(),
        const UsageCard(),
      ],
    ),
  );
}

class _Projects extends StatelessWidget {
  const _Projects();

  @override
  Widget build(BuildContext context) {
    final snapshot = context.state(workspace);
    if (context.state(link) is! Up) {
      return const SizedBox.shrink();
    }
    final shown = snapshot.shownProjects;
    final ids = snapshot.projects.map((project) => project.id).toIList();
    return SmoothScroll(
      builder: (context, controller) => ListView.builder(
        controller: controller,
        itemCount: snapshot.projects.length,
        itemBuilder: (context, index) {
          final project = snapshot.projects[index];
          return ProjectRow(
            key: ValueKey(project.id),
            project: project,
            order: ids,
            look:
                project.id == snapshot.window.focusedProject &&
                    shown.contains(project.id)
                ? RowLook.focused
                : (shown.contains(project.id) ? RowLook.shown : RowLook.hidden),
          );
        },
      ),
    );
  }
}

class _AddProject extends StatelessWidget {
  const _AddProject();

  @override
  Widget build(BuildContext context) => DragTarget<ProjectDrag>(
    onAcceptWithDetails: (details) {
      final ids = context
          .state(workspace, listen: false)
          .projects
          .map((project) => project.id)
          .where((id) => id != details.data.id)
          .toIList();
      unawaited(context.fire(projectsReordered, ids.add(details.data.id)));
    },
    builder: (context, candidates, _) => Press(
      onTap: () => unawaited(context.fire(commanded, Command.addProject)),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(9)),
      foreground: candidates.isEmpty ? null : Tone.accent.color.inset(9),
      child: SizedBox(
        height: 36,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            spacing: 8,
            children: [
              Text(
                "+",
                style: TextStyle(fontSize: 13, color: Tone.muted.color),
              ),
              Expanded(
                child: Text(
                  "Add project",
                  style: TextStyle(fontSize: 13, color: Tone.muted.color),
                ),
              ),
              Text(
                Command.addProject.keys,
                style: TextStyle(fontSize: 11, color: Tone.muted.color),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _SignInReminder extends StatelessWidget {
  const _SignInReminder();

  @override
  Widget build(BuildContext context) {
    final signIn = context.state(status).signIn;
    final expires = signIn.expiresAt.time;
    if (!signIn.expiringSoon || expires == null) {
      return const SizedBox.shrink();
    }
    return Press(
      onTap: () => unawaited(context.router.push(const SignInRoute())),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
        child: Row(
          spacing: 8,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: Tone.amber.color,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Expanded(
              child: Text(
                "Sign in again before ${expires.weekdayTime}",
                style: TextStyle(fontSize: 12, color: Tone.soft.color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FaultLine extends StatelessWidget {
  const _FaultLine();

  @override
  Widget build(BuildContext context) {
    final failed = context.state(fault);
    if (failed == null) {
      return const SizedBox.shrink();
    }
    return Tooltip(
      message: failed.failure.technical,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
        child: Text(
          "Could not ${failed.what}: ${failed.failure.plain}",
          style: TextStyle(fontSize: 11.5, color: Tone.muted.color),
        ),
      ),
    );
  }
}
