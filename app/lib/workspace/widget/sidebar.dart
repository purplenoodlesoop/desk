import "dart:async";

import "package:auto_route/auto_route.dart";
import "package:desk/app/motion.dart";
import "package:desk/app/press.dart";
import "package:desk/app/ring.dart";
import "package:desk/app/router.gr.dart";
import "package:desk/app/tone.dart";
import "package:desk/app/when.dart";
import "package:desk/attention/widget/awaiting_tabs.dart";
import "package:desk/keyboard/model/command.dart";
import "package:desk/keyboard/store/commands.dart";
import "package:desk/keyboard/widget/keystroke.dart";
import "package:desk/link/store/calls.dart";
import "package:desk/machine/model/machine.dart";
import "package:desk/machine/widget/machine_list.dart";
import "package:desk/machine/widget/machine_set.dart";
import "package:desk/status/store/status.dart";
import "package:desk/status/widget/usage_card.dart";
import "package:desk/update/widget/relaunch.dart";
import "package:desk/workspace/model/project_drag.dart";
import "package:desk/workspace/model/sidebar_drag.dart";
import "package:desk/workspace/model/sidebar_width.dart";
import "package:desk/workspace/store/actions.dart";
import "package:desk/workspace/store/shown_sidebar.dart";
import "package:desk/workspace/store/sidebar_drag.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:desk/workspace/widget/sidebar_edge.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

class Sidebar extends StatelessWidget {
  const Sidebar({super.key});

  @override
  Widget build(BuildContext context) {
    final shown = context.state(shownSidebar);
    final width = shown.open + SidebarEdge.width;
    return AnimatedContainer(
      duration: context.state(sidebarDrag) is Dragging
          ? Duration.zero
          : Motion.fold.duration,
      curve: Motion.curve,
      width: shown.pinned ? width : 0,
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topLeft,
          minWidth: width,
          maxWidth: width,
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: SidebarContent()),
              SidebarEdge(left: 19),
            ],
          ),
        ),
      ),
    );
  }
}

class SidebarContent extends StatelessWidget {
  const SidebarContent({super.key});

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SizedBox(height: 28),
      AwaitingTabs(),
      SizedBox(height: 6),
      Expanded(child: MachineList()),
      OnActive(child: _AddProject()),
      OnActive(child: _SignInReminder()),
      RelaunchNotice(),
      OnActive(child: _FaultLine()),
      OnActive(child: UsageCard()),
      _OnThisMac(child: PlanCards()),
    ],
  );
}

/// [child] acting on this Mac, whichever machine is the active one.
class _OnThisMac extends StatelessWidget {
  const _OnThisMac({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      OnMachine(machine: const Machine.local(), child: child);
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
          .toIList();
      if (!ids.contains(details.data.id)) {
        return;
      }
      context.fire(
        projectsReordered,
        ids.remove(details.data.id).add(details.data.id),
      );
    },
    builder: (context, candidates, _) => Press(
      onTap: () => context.fire(commanded, Command.addProject),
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
              const Keystroke(Command.addProject),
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
