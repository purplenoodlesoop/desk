import "package:caffeine/caffeine.dart";
import "package:desk/app/theme.dart";
import "package:desk/attention/widget/awaiting_tabs.dart";
import "package:desk/claude/model/at_work.dart";
import "package:desk/claude/model/printed.dart";
import "package:desk/claude/model/transcript.dart";
import "package:desk/claude/store/refused.dart";
import "package:desk/claude/store/transcripts.dart";
import "package:desk/claude/widget/user_message.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/link/model/link.dart";
import "package:desk/link/store/link.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:desk/workspace/widget/project_list.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart" hide Tab;

const _idle = TurnState.TURN_STATE_IDLE;
const _working = TurnState.TURN_STATE_WORKING;
const _agent = RunKind.RUN_KIND_AGENT;
const _shell = RunKind.RUN_KIND_SHELL;

Tab _tab(String name, [Attention? attention]) => Tab(
  id: name,
  projectId: "p",
  name: name,
  kind: TabKind.TAB_KIND_CLAUDE,
  attention: attention,
);

IMap<String, Transcript> _said(Map<String, (TurnState, List<RunKind>)> all) =>
    all
        .map(
          (tab, said) => MapEntry(
            tab,
            Transcript.unloaded(
              state: ClaudeTabState(
                tabId: tab,
                turn: said.$1,
                runs: [
                  for (final kind in said.$2)
                    Run(kind: kind, status: RunStatus.RUN_STATUS_RUNNING),
                  Run(
                    kind: RunKind.RUN_KIND_AGENT,
                    status: RunStatus.RUN_STATUS_COMPLETED,
                  ),
                ],
              ),
            ),
          ),
        )
        .lock;

void main() {
  test("a tab counts its main session and all beside it, and its project "
      "adds them up", () {
    final said = _said({
      "both": (_working, [_agent, _agent, _shell]),
      "waits": (_idle, [_agent]),
      "rests": (_idle, []),
    });
    final tabs = [for (final name in said.keys) _tab(name)];
    expect(
      {for (final tab in tabs) tab.id: said.atWork(tab).count},
      {"both": 4, "waits": 1, "rests": 0},
    );
    expect(said.atWork(tabs.first).words, "main session · 2 agents · 1 shell");
    expect(said.running(Project(tabs: tabs)), 5);
  });

  test("a finished tab waits for the owner once its agents are done too, and "
      "a shell that runs on holds it up no longer", () {
    const unseen = Attention.ATTENTION_UNSEEN;
    final said = _said({
      "done": (_idle, []),
      "server": (_idle, [_shell]),
      "agents": (_idle, [_agent]),
      "again": (_working, []),
      "asks": (_idle, [_agent]),
      "seen": (_idle, []),
    });
    expect(
      said.awaiting([
        Project(
          tabs: [
            for (final name in ["done", "server", "agents", "again"])
              _tab(name, unseen),
            _tab("asks", Attention.ATTENTION_NEEDS_YOU),
            _tab("seen", Attention.ATTENTION_NONE),
            _tab("hidden", unseen)..labels["hidden"] = "yes",
            _tab("program's", unseen)..labels["source"] = "loop",
          ],
        ),
      ]),
      {"done", "server", "asks"},
    );
  });

  testWidgets("a tab that waits stands above the projects with its project's "
      "name, and not under it", (tester) async {
    final snapshot = WorkspaceSnapshot(
      projects: [
        Project(
          id: "p",
          name: "atlas",
          folder: "/tmp/atlas",
          folding: Folding.FOLDING_OPEN,
          tabs: [_tab("plain"), _tab("done", Attention.ATTENTION_UNSEEN)],
        ),
      ],
    );
    await tester.pumpWidget(
      Caffeine(
        scopeFactory: (_) => Scope(
          overrides: {
            link.overrideWith(Store.accum((_) => const Link.up())),
            workspace.overrideWith(Store.accum((_) => snapshot)),
            refusedTabs.overrideWith(
              Store.accum((_) => const ISetConst<String>({})),
            ),
            transcripts.overrideWith(
              Store.accum((_) => const IMapConst<String, Transcript>({})),
            ),
          },
        ),
        child: MaterialApp(
          theme: Brightness.dark.desk,
          home: const Material(
            child: SizedBox(
              width: 240,
              child: Column(
                children: [
                  AwaitingTabs(),
                  Expanded(child: ProjectList()),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Finder above(String text) => find.descendant(
      of: find.byType(AwaitingTabs),
      matching: find.text(text, findRichText: true),
    );
    expect(above("atlas"), findsOneWidget);
    expect(above("done"), findsOneWidget);
    expect(find.text("done", findRichText: true), findsOneWidget);
    expect(find.text("plain", findRichText: true), findsOneWidget);
  });

  testWidgets("the owner's message is as wide as its text", (tester) async {
    await tester.pumpWidget(
      Caffeine(
        scopeFactory: (_) => Scope(),
        child: MaterialApp(
          theme: Brightness.dark.desk,
          home: Material(
            child: ListView(
              children: [
                for (final compact in [false, true])
                  UserMessage(item: Item(), text: "ok", compact: compact),
              ],
            ),
          ),
        ),
      ),
    );
    for (final text in find.text("ok").evaluate()) {
      final bubble = find
          .ancestor(
            of: find.byElementPredicate((element) => element == text),
            matching: find.byType(DecoratedBox),
          )
          .first;
      expect(tester.getSize(bubble).width, lessThan(80));
      expect(tester.getTopRight(bubble).dx, 800);
    }
  });

  test("what a command printed is told from what the owner wrote", () {
    String? printed(String text) => Item(content: .userText(text)).printed;
    expect(
      printed("<local-command-stdout>Compacted </local-command-stdout>"),
      "Compacted",
    );
    expect(printed("why <local-command-stdout>?"), isNull);
  });
}
