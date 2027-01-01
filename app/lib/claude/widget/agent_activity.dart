import "package:desk/app/tone.dart";
import "package:desk/app/when.dart";
import "package:desk/claude/model/agent_activity.dart";
import "package:desk/claude/model/transcript.dart";
import "package:desk/claude/widget/items.dart";
import "package:desk/claude/widget/tab_watch.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:material_ui/material_ui.dart";

class AgentActivityPanel extends TabWatch<IList<AgentActivity>> {
  const AgentActivityPanel({required super.tab, super.key});

  @override
  IList<AgentActivity> pick(IMap<String, Transcript> value) =>
      value[tab]?.recentAgents ?? const IListConst([]);

  @override
  Widget show(BuildContext context, IList<AgentActivity> value) {
    if (value.isEmpty) {
      return const SizedBox.shrink();
    }
    final now = DateTime.now();
    final names = value.map((entry) => entry.event.name).join(", ");
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 0, 6, 8),
      child: Folded(
        foldKey: "$tab/agent-activity",
        label: "Subagent activity · $names",
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .25,
          ),
          child: SingleChildScrollView(
            primary: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 5,
              children: [
                for (final entry in value)
                  Row(
                    spacing: 8,
                    children: [
                      Expanded(
                        child: Text(
                          entry.event.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: Tone.soft.color,
                          ),
                        ),
                      ),
                      Text(
                        entry.event.action,
                        style: TextStyle(fontSize: 12, color: Tone.muted.color),
                      ),
                      if (entry.at case final at?)
                        Text(
                          at.sent(now),
                          style: TextStyle(
                            fontSize: 12,
                            color: Tone.quiet.color,
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
