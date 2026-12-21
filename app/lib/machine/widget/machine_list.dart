import "dart:async";

import "package:desk/app/scroll/smooth_scroll.dart";
import "package:desk/app/tone.dart";
import "package:desk/app/when.dart";
import "package:desk/link/model/link.dart";
import "package:desk/link/store/link.dart";
import "package:desk/machine/store/machines.dart";
import "package:desk/machine/widget/machine_set.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:desk/workspace/widget/project_list.dart";
import "package:desk/workspace/widget/project_row.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

/// The sidebar's projects: this Mac's alone, or with several machines each
/// machine's under its name.
class MachineList extends StatelessWidget {
  const MachineList({super.key});

  @override
  Widget build(BuildContext context) {
    final set = MachineSet.of(context);
    if (set == null || !set.several) {
      return const ProjectList();
    }
    return SmoothScroll(
      builder: (context, controller) => ListView(
        controller: controller,
        children: [
          for (final machine in set.machines)
            Listener(
              key: ValueKey(machine.name),
              behavior: HitTestBehavior.translucent,
              onPointerDown: (_) =>
                  unawaited(set.app.fire(machineChosen, machine.name)),
              child: OnMachine(
                machine: machine,
                child: _Section(
                  name: machine.name,
                  active: machine.name == set.activeMachine.name,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.name, required this.active});

  final String name;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final snapshot = context.state(workspace);
    final state = context.state(link);
    final ids = snapshot.projects.map((project) => project.id).toIList();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Header(name: name, active: active, link: state),
          IgnorePointer(
            ignoring: state is Down,
            child: Opacity(
              opacity: state is Down ? 0.55 : 1,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final project in snapshot.projects)
                    ProjectEntry(
                      key: ValueKey(project.id),
                      project: project,
                      order: ids,
                      look: switch (snapshot.lookOf(project.id)) {
                        RowLook.focused when !active => RowLook.shown,
                        final look => look,
                      },
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.name, required this.active, required this.link});

  final String name;
  final bool active;
  final Link link;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 2,
      children: [
        Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: active ? Tone.text.color : Tone.muted.color,
          ),
        ),
        if (link case Down(:final since))
          Text(
            "offline since ${since.sent(DateTime.now())}",
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11.5, color: Tone.quiet.color),
          ),
      ],
    ),
  );
}
