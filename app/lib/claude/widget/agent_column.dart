import "package:desk/app/family.dart";
import "package:desk/app/menu_entry.dart";
import "package:desk/app/tone.dart";
import "package:desk/claude/model/at_work.dart";
import "package:desk/claude/model/labels.dart";
import "package:desk/claude/store/actions.dart";
import "package:desk/claude/store/endings.dart";
import "package:desk/claude/widget/menu_column.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/workspace/model/agents.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart" hide Tab;

/// Who goes on with the conversation.
class AgentColumn extends StatelessWidget {
  const AgentColumn({
    required this.tab,
    required this.agents,
    required this.chosen,
    super.key,
  });

  final String tab;
  final IList<Agent> agents;
  final Agent chosen;

  @override
  Widget build(BuildContext context) => MenuColumn(
    title: "Agent",
    children: [
      for (final agent in agents)
        MenuChoice(
          label: agent.name,
          chosen: agent.id == chosen.id,
          onPressed: () => context.fire(
            agentSet,
            SetAgentRequest(tabId: tab, agentId: agent.id),
          ),
        ),
    ],
  );
}

/// From when on the choice of an agent counts. What the one that has the
/// conversation left running ends with a change, so that is asked once more.
class AgentNote extends StatelessWidget {
  const AgentNote({
    required this.tab,
    required this.state,
    required this.agents,
    required this.chosen,
    super.key,
  });

  final Tab tab;
  final ClaudeTabState state;
  final IList<Agent> agents;
  final Agent chosen;

  @override
  Widget build(BuildContext context) {
    final now = tab.agent.name;
    if (context.state(endings)[tab.id] case (final id, final runs)) {
      final next = agents.named(id).name;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Line("What $now left running ends when $next goes on:"),
          for (final run in runs) _Line(run, command: true),
          MenuEntry(
            onPressed: () => context.fire(
              agentSet,
              SetAgentRequest(
                tabId: tab.id,
                agentId: id,
                endingConfirmed: true,
              ),
            ),
            closeOnActivate: false,
            child: Text(
              "Go on with $next",
              style: TextStyle(color: Tone.accent.color),
            ),
          ),
          MenuEntry(
            onPressed: () => context.fire(endingDropped, tab.id),
            closeOnActivate: false,
            child: Text("Stay with $now"),
          ),
        ],
      );
    }
    return _Line(switch (state.duringTurn || state.goesOn) {
      _ when state.nextAgent.isNotEmpty =>
        "${chosen.name} goes on once $now is done, and your queue waits for "
            "it. Choosing $now again undoes this.",
      true =>
        "Another agent takes effect once $now is done, and your queue then "
            "goes to it.",
      false => "Takes effect with your next message.",
    });
  }
}

class _Line extends StatelessWidget {
  const _Line(this.text, {this.command = false});

  final String text;
  final bool command;

  /// What the popup is made as wide as for a line: it takes the width that the
  /// columns have.
  static const _asks = 330.0;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(maxWidth: _asks),
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
    child: Text(
      text,
      maxLines: command ? 1 : null,
      overflow: command ? TextOverflow.ellipsis : null,
      style: TextStyle(
        fontFamily: command ? Family.mono.name : null,
        fontSize: 11,
        height: 1.4,
        color: command ? Tone.soft.color : Tone.quiet.color,
      ),
    ),
  );
}
