import "package:desk/app/tone.dart";
import "package:desk/app/when.dart";
import "package:desk/link/model/link.dart";
import "package:desk/link/store/link.dart";
import "package:desk/machine/model/remote_tab.dart";
import "package:desk/machine/widget/machine_set.dart";
import "package:desk/workspace/model/shown.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:desk/workspace/widget/tab_card.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

/// A tab of another machine in the window, drawn in that machine's scope.
/// While the machine is unreachable the pane says so and keeps its place; the
/// tab comes back by itself once the machine answers.
class RemotePane extends StatelessWidget {
  const RemotePane({required this.remote, super.key});

  final RemoteTab remote;

  @override
  Widget build(BuildContext context) {
    final machine = MachineSet.of(context)?.named(remote.machine);
    if (machine == null) {
      return _Notice(
        title: remote.machine,
        line: "is not one of desk's machines",
      );
    }
    return OnMachine(
      machine: machine,
      child: _Pane(remote: remote),
    );
  }
}

class _Pane extends StatelessWidget {
  const _Pane({required this.remote});

  final RemoteTab remote;

  @override
  Widget build(BuildContext context) => switch (context.state(link)) {
    Down(:final since) => _Notice(
      title: remote.machine,
      line: "is offline since ${since.sent(DateTime.now())}",
    ),
    Connecting() => _Notice(title: remote.machine, line: "is connecting"),
    Up() when context.state(workspace).tab(remote.tab) == null =>
      const SizedBox.shrink(),
    Up() => TabCard(tabId: remote.tab),
  };
}

class _Notice extends StatelessWidget {
  const _Notice({required this.title, required this.line});

  final String title;
  final String line;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Tone.panel.color,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Center(
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: "$title ",
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Tone.text.color,
              ),
            ),
            TextSpan(text: line),
          ],
        ),
        style: TextStyle(fontSize: 13, color: Tone.muted.color),
      ),
    ),
  );
}
