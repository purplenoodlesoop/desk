import "dart:async";

import "package:auto_route/auto_route.dart";
import "package:caffeine/caffeine.dart";
import "package:desk/app/tone.dart";
import "package:desk/app/watch.dart";
import "package:desk/claude/model/at_work.dart";
import "package:desk/claude/model/transcript.dart";
import "package:desk/claude/store/transcripts.dart";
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

/// Every tab on every machine that waits for the owner, or is done and not
/// seen yet, first on the home screen: one tap opens it.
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
  Widget build(BuildContext context) => _Entries(
    machine: machine,
    projects: context.state(workspace).projects.toIList(),
  );
}

class _Entries extends Watch<IMap<String, Transcript>, ISet<String>> {
  const _Entries({required this.machine, required this.projects});

  final String machine;
  final IList<Project> projects;

  @override
  Store<IMap<String, Transcript>> get store => transcripts;

  @override
  ISet<String> pick(IMap<String, Transcript> value) => value.awaiting(projects);

  @override
  Widget show(BuildContext context, ISet<String> value) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final project in projects)
        for (final tab in project.listedTabs)
          if (value.contains(tab.id))
            _Entry(machine: machine, project: project, tab: tab),
    ],
  );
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
      color: tab.asks ? Tone.amberRing.color : Tone.accentWash.color,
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
              AttentionDot(
                attention: tab.asks
                    ? Attention.ATTENTION_NEEDS_YOU
                    : Attention.ATTENTION_UNSEEN,
              ),
              if (tab.forkedFrom.isNotEmpty) const ForkSign(),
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
                      "${project.name} · $machine · "
                      "${tab.asks ? "needs you" : "finished"}",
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
