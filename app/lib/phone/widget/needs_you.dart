import "dart:async";

import "package:auto_route/auto_route.dart";
import "package:desk/app/tone.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/machine/model/machine.dart";
import "package:desk/machine/widget/machine_set.dart";
import "package:desk/phone/phone_router.gr.dart";
import "package:desk/workspace/model/tab_labels.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:desk/workspace/widget/marks.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart" hide Tab;

/// Every tab on every machine that waits on the owner, first on the home
/// screen: one tap opens it.
class NeedsYou extends StatelessWidget {
  const NeedsYou({super.key});

  @override
  Widget build(BuildContext context) {
    final machines =
        MachineSet.of(context)?.machines ?? const IListConst<Machine>([]);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final machine in machines)
          OnMachine(
            machine: machine,
            child: _Waiting(machine: machine.name),
          ),
      ],
    );
  }
}

class _Waiting extends StatelessWidget {
  const _Waiting({required this.machine});

  final String machine;

  @override
  Widget build(BuildContext context) {
    final waiting = [
      for (final project in context.state(workspace).projects)
        for (final tab in project.listedTabs)
          if (tab.attention == Attention.ATTENTION_NEEDS_YOU) (project, tab),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (project, tab) in waiting)
          _Entry(machine: machine, project: project, tab: tab),
      ],
    );
  }
}

class _Entry extends StatelessWidget {
  const _Entry({
    required this.machine,
    required this.project,
    required this.tab,
  });

  final String machine;
  final Project project;
  final Tab tab;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Material(
      color: Tone.amberRing.color,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => unawaited(
          context.router.push(PhoneTabRoute(machine: machine, tab: tab.id)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            spacing: 10,
            children: [
              const AttentionDot(attention: Attention.ATTENTION_NEEDS_YOU),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tab.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Tone.bright.color),
                    ),
                    Text(
                      "${project.name} · $machine · needs you",
                      style: TextStyle(fontSize: 12, color: Tone.soft.color),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
