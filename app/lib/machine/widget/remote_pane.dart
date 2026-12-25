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
/// While the machine is unreachable the pane says so and keeps what the tab
/// last showed; it goes on by itself once the machine answers.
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
  Widget build(BuildContext context) {
    final away = switch (context.state(link)) {
      Up() => null,
      Connecting() => "is connecting",
      Down(:final since) => "is offline since ${since.sent(DateTime.now())}",
    };
    final there = context.state(workspace).tab(remote.tab) != null;
    if (away == null) {
      return there ? TabCard(tabId: remote.tab) : const SizedBox.shrink();
    }
    // What was said stays to be read while the machine is away.
    return there
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 4,
            children: [
              AwayLine(
                machine: remote.machine,
                line: "$away. Trying to reach it again…",
              ),
              Expanded(child: TabCard(tabId: remote.tab)),
            ],
          )
        : _Notice(title: remote.machine, line: away);
  }
}

/// Says over a tab that its machine is away and what it shows is from before.
class AwayLine extends StatelessWidget {
  const AwayLine({required this.machine, required this.line, super.key});

  final String machine;
  final String line;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Tone.panel.color,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      child: _Said(title: machine, line: line),
    ),
  );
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
      child: _Said(title: title, line: line),
    ),
  );
}

class _Said extends StatelessWidget {
  const _Said({required this.title, required this.line});

  final String title;
  final String line;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        TextSpan(
          text: "$title ",
          style: TextStyle(fontWeight: FontWeight.w600, color: Tone.text.color),
        ),
        TextSpan(text: line),
      ],
    ),
    style: TextStyle(fontSize: 13, color: Tone.muted.color),
  );
}
