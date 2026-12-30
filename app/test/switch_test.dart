import "package:caffeine/caffeine.dart";
import "package:desk/app/theme.dart";
import "package:desk/claude/model/composer.dart";
import "package:desk/claude/model/transcript.dart";
import "package:desk/claude/store/actions.dart";
import "package:desk/claude/store/composers.dart";
import "package:desk/claude/store/endings.dart";
import "package:desk/claude/store/transcripts.dart";
import "package:desk/claude/widget/composer_box.dart";
import "package:desk/claude/widget/header.dart";
import "package:desk/claude/widget/settings_menu.dart";
import "package:desk/gen/desk/v1/claude.pbgrpc.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/link/model/link.dart";
import "package:desk/link/store/calls.dart";
import "package:desk/link/store/desk.dart";
import "package:desk/link/store/link.dart";
import "package:desk/workspace/model/agents.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:flutter_test/flutter_test.dart";
import "package:grpc/grpc.dart";
import "package:material_ui/material_ui.dart" hide Tab;

/// A deskd whose tab has a shell running, and models for each agent.
final class _Claude extends ClaudeServiceBase {
  final set = <SetAgentRequest>[];
  final asked = <String>[];

  @override
  Future<SetAgentResponse> setAgent(
    ServiceCall call,
    SetAgentRequest request,
  ) async {
    set.add(request);
    return SetAgentResponse(
      wouldEnd: request.endingConfirmed ? [] : ["npm run dev"],
    );
  }

  @override
  Future<ListModelsResponse> listModels(
    ServiceCall call,
    ListModelsRequest request,
  ) async {
    asked.add(request.tabId);
    return ListModelsResponse(models: [Model(value: "m${asked.length}")]);
  }

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final _moved = Event<WorkspaceSnapshot>(debugLabel: "moved");

WorkspaceSnapshot _with(Tab tab, {bool codex = true}) => WorkspaceSnapshot(
  projects: [
    Project(id: "p", tabs: [tab]),
  ],
  agents: [
    Agent(id: "codex", name: "Codex", available: codex),
    Agent(id: "kiro", name: "Kiro"),
  ],
);

final _claudes = Tab(id: "t", projectId: "p", kind: TabKind.TAB_KIND_CLAUDE);
final _codexs = Tab(
  id: "t",
  projectId: "p",
  kind: TabKind.TAB_KIND_AGENT,
  agentId: "codex",
  agentName: "Codex",
);

void main() {
  Future<List<SetAgentRequest>> popup(
    WidgetTester tester, {
    bool codex = true,
    ClaudeTabState? state,
  }) async {
    final set = <SetAgentRequest>[];
    await tester.pumpWidget(
      Caffeine(
        scopeFactory: (_) => Scope()
          ..read(
            Store<bool>.accum((ctx) {
              ctx.on(agentSet).run((request) {
                set.add(request);
                endingTold(ctx, (
                  request,
                  [if (!request.endingConfirmed) "npm run dev"].lock,
                ));
              });
              return true;
            }),
          ),
        child: MaterialApp(
          theme: Brightness.dark.desk,
          home: Material(
            child: Align(
              alignment: Alignment.topLeft,
              child: SettingsMenu(
                tab: _claudes,
                state: state ?? ClaudeTabState(model: "opus"),
                models: [Model(value: "opus")].lock,
                agents: _with(_claudes, codex: codex).agentsFor(_claudes),
                compact: false,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(HeaderButton));
    await tester.pumpAndSettle();
    return set;
  }

  testWidgets("the popup offers the agents of the machine, and none where "
      "Claude is the only one", (tester) async {
    await popup(tester);
    expect(find.text("Codex"), findsOneWidget);
    expect(find.text("Kiro"), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await popup(tester, codex: false);
    expect(find.text("Agent"), findsNothing);
  });

  testWidgets("what still runs ends with a change of agent only after the "
      "owner said so once more", (tester) async {
    final set = await popup(tester);
    await tester.tap(find.text("Codex"));
    await tester.pumpAndSettle();
    expect(find.text("npm run dev"), findsOneWidget);
    expect(find.text("Model"), findsNothing);
    await tester.tap(find.text("Stay with Claude"));
    await tester.pumpAndSettle();
    expect(find.text("npm run dev"), findsNothing);
    expect(set.map((each) => each.endingConfirmed), [false]);

    await tester.tap(find.text("Codex"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Go on with Codex"));
    await tester.pumpAndSettle();
    expect(
      set.last,
      SetAgentRequest(tabId: "t", agentId: "codex", endingConfirmed: true),
    );
    expect(find.text("npm run dev"), findsNothing);
  });

  testWidgets("once an agent is to go on, the popup is about its settings and "
      "not those of the one at work", (tester) async {
    ClaudeTabState waiting([NextSettings? next]) => ClaudeTabState(
      model: "opus",
      permissionMode: "bypassPermissions",
      turn: TurnState.TURN_STATE_WORKING,
      nextAgent: "codex",
      nextSettings: next,
    );
    await popup(
      tester,
      state: waiting(
        NextSettings(
          model: "astra",
          effort: "high",
          permissionMode: "default",
          models: [
            Model(value: "usual", efforts: ["high"]),
            Model(value: "astra"),
          ],
        ),
      ),
    );
    for (final its in ["astra", "high", "ask", "auto"]) {
      expect(find.text(its), findsOneWidget);
    }
    expect(find.text("opus"), findsNothing);
    expect(find.text("bypass"), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await popup(tester, state: waiting());
    expect(find.text("Codex"), findsOneWidget);
    expect(find.text("Model"), findsNothing);
    expect(find.text("Mode"), findsNothing);
  });

  testWidgets("the input box names who hears what is sent now: the agent that "
      "is to go on, once one is chosen", (tester) async {
    for (final (tab, next, who) in [
      (_claudes, "", "Claude"),
      (_claudes, "codex", "Codex"),
      (_codexs, "", "Codex"),
      (_codexs, "claude", "Claude"),
    ]) {
      await tester.pumpWidget(
        Caffeine(
          key: UniqueKey(),
          scopeFactory: (_) => Scope(
            overrides: {
              workspace.overrideWith(Store.accum((_) => _with(tab))),
              composers.overrideWith(
                Store.accum(
                  (_) => IMap({
                    "t": Composer(
                      field: TextEditingController(),
                      focus: FocusNode(),
                    ),
                  }),
                ),
              ),
              transcripts.overrideWith(
                Store.accum(
                  (_) => IMap({
                    "t": Transcript.loaded(
                      sequence: 1,
                      items: const IListConst([]),
                      state: ClaudeTabState(
                        tabId: "t",
                        turn: TurnState.TURN_STATE_WORKING,
                        nextAgent: next,
                      ),
                    ),
                  }),
                ),
              ),
            },
          ),
          child: MaterialApp(
            home: Material(child: ComposerBox(entry: tab)),
          ),
        ),
      );
      expect(find.textContaining("Message $who"), findsOneWidget);
    }
  });

  test("what deskd says would end is kept to ask about, and another agent in "
      "the tab has its models asked for", () async {
    final claude = _Claude();
    final server = Server.create(services: [claude]);
    await server.serve(address: "127.0.0.1", port: 0);
    addTearDown(() => server.shutdown().ignore());
    final scope = Scope(
      overrides: {
        desk.overrideWith(Desk.at("127.0.0.1", server.port ?? 0)),
        link.overrideWith(Store.accum((_) => const Link.up())),
        workspace.overrideWith(
          Store.accum((ctx) {
            ctx.on(_moved).set((next) => next);
            return _with(_claudes);
          }),
        ),
        shownTabs.overrideWith(Store.accum((_) => ["t"].lock)),
        transcripts.overrideWith(
          Store.accum(
            (_) => IMap({
              "t": Transcript.loaded(
                sequence: 1,
                items: const IListConst([]),
                state: ClaudeTabState(tabId: "t"),
              ),
            }),
          ),
        ),
      },
    );
    addTearDown(scope.dispose);
    scope
      ..read(fault)
      ..read(claudeActions)
      ..read(endings)
      ..read(models);
    Future<void> until(bool Function() done) async {
      for (var i = 0; i < 300 && !done(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(done(), isTrue);
    }

    final request = SetAgentRequest(tabId: "t", agentId: "codex");
    scope.fire(agentSet, request);
    await until(() => scope.read(endings)["t"] != null);
    scope.fire(agentSet, request.deepCopy()..endingConfirmed = true);
    await until(() => scope.read(endings).isEmpty);

    final named = _claudes.deepCopy()..name = "queue";
    await scope.fire(_moved, _with(named)).settled;
    await until(() => claude.asked.length == 1);
    await scope.fire(_moved, _with(_codexs)).settled;
    await until(() => scope.read(models)["t"]?.firstOrNull?.value == "m2");
  });
}
