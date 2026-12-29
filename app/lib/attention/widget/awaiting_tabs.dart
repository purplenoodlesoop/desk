import "package:caffeine/caffeine.dart";
import "package:desk/app/motion.dart";
import "package:desk/app/watch.dart";
import "package:desk/claude/model/at_work.dart";
import "package:desk/claude/model/transcript.dart";
import "package:desk/claude/store/transcripts.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/link/model/link.dart";
import "package:desk/link/store/link.dart";
import "package:desk/machine/model/machine.dart";
import "package:desk/machine/widget/machine_set.dart";
import "package:desk/workspace/model/tab_labels.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:desk/workspace/widget/tab_row.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart" hide Tab;

/// Every tab of every machine that waits for the owner, above the projects
/// and always in view: those that ask something, and those that are done and
/// not seen yet. A tab stands here instead of under its project, and goes
/// back there once it has been seen to.
class AwaitingTabs extends StatelessWidget {
  const AwaitingTabs({super.key});

  /// Beyond this it scrolls, so that the projects keep their room.
  static const _most = 260.0;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxHeight: _most),
    child: SingleChildScrollView(
      child: AnimatedSize(
        duration: Motion.fold.duration,
        curve: Motion.curve,
        alignment: Alignment.topCenter,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final machine
                in MachineSet.of(context)?.machines ?? [const Machine.local()])
              OnMachine(machine: machine, child: const _OfMachine()),
          ],
        ),
      ),
    ),
  );
}

class _OfMachine extends StatelessWidget {
  const _OfMachine();

  @override
  Widget build(BuildContext context) => context.state(link) is Up
      ? _Awaiting(snapshot: context.state(workspace))
      : const SizedBox(width: double.infinity);
}

class _Awaiting extends Watch<IMap<String, Transcript>, ISet<String>> {
  const _Awaiting({required this.snapshot});

  final WorkspaceSnapshot snapshot;

  @override
  Store<IMap<String, Transcript>> get store => transcripts;

  @override
  ISet<String> pick(IMap<String, Transcript> value) =>
      value.awaiting(snapshot.projects);

  @override
  Widget show(BuildContext context, ISet<String> value) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final project in snapshot.projects)
        for (final tab in project.listedTabs)
          if (value.contains(tab.id))
            Padding(
              key: ValueKey(tab.id),
              padding: const EdgeInsets.only(bottom: 4),
              child: TabRow(
                project: project,
                tab: tab,
                focused: tab.id == snapshot.window.focusedTab,
                awaiting: true,
              ),
            ),
      if (value.isNotEmpty) const SizedBox(height: 8),
    ],
  );
}
