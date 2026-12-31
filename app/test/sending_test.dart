import "dart:async";

import "package:caffeine/caffeine.dart";
import "package:desk/app/theme.dart";
import "package:desk/claude/model/composer.dart";
import "package:desk/claude/store/actions.dart";
import "package:desk/claude/store/composers.dart";
import "package:desk/claude/store/composing.dart";
import "package:desk/gen/desk/v1/claude.pbgrpc.dart";
import "package:desk/gen/desk/v1/tabs.pbgrpc.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/link/model/link.dart";
import "package:desk/link/store/calls.dart";
import "package:desk/link/store/desk.dart";
import "package:desk/link/store/link.dart";
import "package:desk/link/widget/call_note.dart";
import "package:desk/machine/store/remote.dart";
import "package:desk/workspace/store/tab_actions.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:flutter_test/flutter_test.dart";
import "package:grpc/grpc.dart";
import "package:material_ui/material_ui.dart" hide Image, Tab;

/// Answers nothing until it is told to.
final class _Claude extends ClaudeServiceBase {
  final sent = <String>[];
  final drafts = Completer<void>();
  final sends = Completer<void>();

  @override
  Future<SaveDraftResponse> saveDraft(
    ServiceCall call,
    SaveDraftRequest request,
  ) async {
    await drafts.future;
    return SaveDraftResponse();
  }

  @override
  Future<SendResponse> send(ServiceCall call, SendRequest request) async {
    sent.add(request.text);
    await sends.future;
    return SendResponse();
  }

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _reason = "Codex is working: stop it first";

/// A deskd that refuses whatever is asked of it, and says why.
final class _RefusingClaude extends ClaudeServiceBase {
  final drafts = <Draft>[];

  Never get _refused => throw const GrpcError.failedPrecondition(_reason);

  @override
  Future<SendResponse> send(ServiceCall call, SendRequest request) async =>
      _refused;

  @override
  Future<RewindResponse> rewind(
    ServiceCall call,
    RewindRequest request,
  ) async => _refused;

  @override
  Future<SetAgentResponse> setAgent(
    ServiceCall call,
    SetAgentRequest request,
  ) async => _refused;

  @override
  Future<SaveDraftResponse> saveDraft(
    ServiceCall call,
    SaveDraftRequest request,
  ) async {
    drafts.add(request.draft);
    return SaveDraftResponse();
  }

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _RefusingTabs extends TabsServiceBase {
  @override
  Future<ForkResponse> fork(ServiceCall call, ForkRequest request) async =>
      throw const GrpcError.failedPrecondition(_reason);

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final _workspace = WorkspaceSnapshot(
  projects: [
    Project(
      id: "p",
      tabs: [Tab(id: "t", projectId: "p", kind: TabKind.TAB_KIND_CLAUDE)],
    ),
  ],
);

Link _down() => Link.down(
  reason: "Reconnecting to deskd…",
  detail: "",
  retryAt: DateTime.now(),
  since: DateTime.now(),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<Scope> machine(List<Service> services, List<String> checks) async {
    final server = Server.create(services: services);
    await server.serve(address: "127.0.0.1", port: 0);
    addTearDown(() => server.shutdown().ignore());
    final scope = Scope(
      overrides: {
        desk.overrideWith(Desk.at("127.0.0.1", server.port ?? 0)),
        remoteMachine.overrideWith(Store.accum((_) => "Mac")),
        callPatience.overrideWith(
          Store.accum((_) => const Duration(milliseconds: 60)),
        ),
        deskWorkspace.overrideWith(Store.accum((_) => _workspace)),
        link.overrideWith(
          Store.accum((ctx) {
            ctx.on(checked).run((_) => checks.add("checked"));
            return const Link.up();
          }),
        ),
      },
    );
    addTearDown(scope.dispose);
    scope
      ..read(link)
      ..read(fault)
      ..read(lagging)
      ..read(underway)
      ..read(composers)
      ..read(claudeActions)
      ..read(closingTab)
      ..read(composing);
    return scope;
  }

  Future<(Scope, _Claude, List<String>)> tab() async {
    final claude = _Claude();
    final checks = <String>[];
    return (await machine([claude], checks), claude, checks);
  }

  Future<void> until(bool Function() done) async {
    for (var i = 0; i < 300 && !done(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(done(), isTrue);
  }

  test("a message goes while a draft before it has no answer", () async {
    final (scope, claude, _) = await tab();
    scope.fire(draftTyped, SaveDraftRequest(tabId: "t"));
    await Future<void>.delayed(const Duration(milliseconds: 700));
    scope.fire(messageSent, SendRequest(tabId: "t", text: "now"));
    await until(() => claude.sent.contains("now"));
    claude.drafts.complete();
    claude.sends.complete();
    await until(() => scope.read(lagging).isEmpty);
    expect(scope.read(fault), isNull);
  });

  test("a call that takes long is told, and has the link asked", () async {
    final (scope, claude, checks) = await tab();
    scope.fire(messageSent, SendRequest(tabId: "t", text: "now"));
    await until(() => scope.read(lagging).isNotEmpty);
    expect(scope.read(lagging).single.what, "send the message");
    expect(checks, ["checked"]);
    claude.sends.complete();
    await until(() => scope.read(lagging).isEmpty);
  });

  test("a message that did not go through is back in the input box, before "
      "what was typed since", () async {
    final (scope, claude, _) = await tab();
    final composer = scope.read(composers)["t"]!;
    scope.fire(
      messageSent,
      SendRequest(
        tabId: "t",
        text: "first",
        images: [Image(key: "k")],
      ),
    );
    await until(() => claude.sent.isNotEmpty);
    composer.field.text = "second";
    claude.sends.completeError(const GrpcError.unavailable("gone"));
    await until(() => scope.read(fault) != null);
    expect(composer.field.text, "first\n\nsecond");
    expect(scope.read(composers)["t"]!.images.single.key, "k");
  });

  test("what deskd refuses is told with its reason, and leaves what is typed "
      "where it was", () async {
    final claude = _RefusingClaude();
    final scope = await machine([claude, _RefusingTabs()], []);
    Composer composer() => scope.read(composers)["t"]!;
    composer().field.text = "look at this";
    await scope.fire(composerChanged, (
      "t",
      (Composer c) => c.withImages([Image(key: "k")]),
    )).settled;
    for (final (what, ask) in [
      (
        "switch the agent",
        () =>
            scope.fire(agentSet, SetAgentRequest(tabId: "t", agentId: "codex")),
      ),
      ("fork the conversation", () => scope.fire(tabForked, ("t", "m"))),
      ("go back", () => scope.fire(rewound, ("t", "m"))),
      ("send the message", () => scope.fire(submitted, ("t", false))),
    ]) {
      ask();
      await until(() => scope.read(fault)?.what == what);
      expect(scope.read(fault)?.failure.plain, _reason);
      await until(() => composer().field.text == "look at this");
      expect(composer().images.single.key, "k");
    }
    await until(
      () =>
          claude.drafts.lastOrNull?.images.singleOrNull?.key == "k" &&
          scope.read(underway) == 0,
    );
  });

  testWidgets("the phone's tab says that a machine is away", (tester) async {
    await tester.pumpWidget(
      Caffeine(
        scopeFactory: (_) =>
            Scope(overrides: {link.overrideWith(Store.accum((_) => _down()))}),
        child: MaterialApp(
          theme: Brightness.dark.desk,
          home: const Material(child: CallNote()),
        ),
      ),
    );
    expect(find.text("Reconnecting to deskd…"), findsOneWidget);
  });
}
