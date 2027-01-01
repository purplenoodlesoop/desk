import "dart:convert";

import "package:caffeine/caffeine.dart";
import "package:desk/claude/model/agent_activity.dart";
import "package:desk/claude/model/transcript.dart";
import "package:desk/claude/store/transcripts.dart";
import "package:desk/claude/widget/agent_activity.dart";
import "package:desk/claude/widget/runs_panel.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";

Item _event(String name, String kind) => Item(
  content: ItemContentToolCall(
    ToolCall(
      name: "Tool",
      done: true,
      inputJson: jsonEncode({
        "agentThreadId": "thread-$name",
        "agentPath": "/root/$name",
        "activityKind": kind,
      }),
    ),
  ),
);

Transcript _replay(List<Item> items, {List<Run>? runs}) => Transcript.loaded(
  sequence: 1,
  items: items.lock,
  state: ClaudeTabState(tabId: "a", runs: runs),
);

Widget _panel(Transcript transcript) => Caffeine(
  scopeFactory: (_) => Scope(
    overrides: {
      transcripts.overrideWith(Store.accum((_) => IMap({"a": transcript}))),
    },
  ),
  child: const MaterialApp(
    home: Material(
      child: Align(
        alignment: Alignment.bottomLeft,
        child: SizedBox(
          width: 300,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RunsPanel(tab: "a"),
              AgentActivityPanel(tab: "a"),
            ],
          ),
        ),
      ),
    ),
  ),
);

void main() {
  test("activity is scoped to a child thread and the current agent", () {
    final replay = _replay([
      _event("old", "started"),
      Item(content: ItemContentAgentChange(AgentChange(agentId: "codex"))),
      _event("desk", "started"),
      _event("desk", "completed"),
      _event("desk", "interacted"),
      _event("research", "interrupted"),
      _event("unknown", "waiting"),
      _event("nested", "started")..parentToolUseId = "outer",
      Item(
        content: ItemContentToolCall(
          ToolCall(name: "Tool", inputJson: '{"activityKind":'),
        ),
      ),
    ]);
    expect(replay.recentAgents.map((entry) => entry.event.action), [
      "Interrupted",
      "Contacted",
    ]);
    expect(replay.recentAgents.last.event.name, "desk");
  });

  testWidgets("a completed notification is not a completed child", (
    tester,
  ) async {
    await tester.pumpWidget(
      _panel(
        _replay([
          _event("desk", "interacted"),
          _event("recovery", "interacted"),
          _event("computer", "completed"),
          _event("computer", "interacted"),
        ]),
      ),
    );
    final label = find.text("Subagent activity · computer, recovery, desk");
    await tester.tap(label);
    await tester.pumpAndSettle();
    expect(find.text("Contacted"), findsNWidgets(3));
    expect(find.text("Completed"), findsNothing);
    expect(find.text("Stop"), findsNothing);
  });

  testWidgets(
    "live child sessions replace historical markers and fit a phone",
    (tester) async {
      await tester.pumpWidget(
        _panel(
          _replay(
            [_event("old", "started")],
            runs: [
              for (var index = 0; index < 20; index++)
                Run(
                  id: "child-$index",
                  kind: RunKind.RUN_KIND_AGENT,
                  agentType: "reviewer-$index",
                  status: RunStatus.RUN_STATUS_RUNNING,
                ),
            ],
          ),
        ),
      );
      expect(find.textContaining("Subagent activity"), findsNothing);
      await tester.tap(find.textContaining("20 agents · reviewer-0"));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text("reviewer-0"), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
