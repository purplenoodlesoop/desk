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

/// Who goes on with the conversation, and from when on. What the agent that
/// has it left running ends with a change, so that is asked once more.
class AgentColumn extends StatelessWidget {
  const AgentColumn({
    required this.tab,
    required this.state,
    required this.agents,
    super.key,
  });

  final Tab tab;
  final ClaudeTabState state;
  final IList<Agent> agents;

  String _name(String id) =>
      agents.where((agent) => agent.id == id).firstOrNull?.name ?? id;

  @override
  Widget build(BuildContext context) {
    final now = tab.agent;
    final next = state.nextAgent;
    void choose(String agent, {bool confirmed = false}) => context.fire(
      agentSet,
      SetAgentRequest(
        tabId: tab.id,
        agentId: agent,
        endingConfirmed: confirmed,
      ),
    );
    return MenuColumn(
      title: "Agent",
      children: [
        for (final agent in agents)
          MenuChoice(
            label: agent.name,
            chosen: agent.id == (next.isEmpty ? now.id : next),
            onPressed: () => choose(agent.id),
          ),
        if (context.state(endings)[tab.id] case (final agent, final runs)) ...[
          _Note(
            "What ${now.name} left running ends when "
            "${_name(agent)} goes on:",
          ),
          for (final run in runs) _Run(run),
          MenuEntry(
            onPressed: () => choose(agent, confirmed: true),
            closeOnActivate: false,
            child: Text(
              "Go on with ${_name(agent)}",
              style: TextStyle(color: Tone.accent.color),
            ),
          ),
          MenuEntry(
            onPressed: () => context.fire(endingDropped, tab.id),
            closeOnActivate: false,
            child: Text("Stay with ${now.name}"),
          ),
        ] else
          _Note(switch (state.duringTurn || state.goesOn) {
            _ when next.isNotEmpty =>
              "${_name(next)} goes on once ${now.name} is done, and your "
                  "queue waits for it. Choosing ${now.name} again undoes this.",
            true =>
              "Takes effect once ${now.name} is done, and your queue then "
                  "goes to the new agent.",
            false => "Takes effect with your next message.",
          }),
      ],
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => _Narrow(
    child: Text(
      text,
      style: TextStyle(fontSize: 11, height: 1.4, color: Tone.quiet.color),
    ),
  );
}

class _Run extends StatelessWidget {
  const _Run(this.command);

  final String command;

  @override
  Widget build(BuildContext context) => _Narrow(
    child: Text(
      command,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontFamily: Family.mono.name,
        fontSize: 11,
        color: Tone.soft.color,
      ),
    ),
  );
}

class _Narrow extends StatelessWidget {
  const _Narrow({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(maxWidth: 170),
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
    child: child,
  );
}
