import "package:caffeine/caffeine.dart";
import "package:desk/app/glyph.dart";
import "package:desk/attention/store/window_focus.dart";
import "package:desk/claude/model/composer.dart";
import "package:desk/claude/model/transcript.dart";
import "package:desk/claude/store/actions.dart";
import "package:desk/claude/store/composers.dart";
import "package:desk/claude/store/transcripts.dart";
import "package:desk/claude/widget/composer_box.dart";
import "package:desk/claude/widget/selectable.dart";
import "package:desk/gen/desk/v1/claude.pbgrpc.dart";
import "package:desk/gen/desk/v1/workspace.pbgrpc.dart";
import "package:desk/keyboard/model/key_hints.dart";
import "package:desk/link/store/desk.dart";
import "package:desk/phone/store/seen.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:flutter_test/flutter_test.dart";
import "package:grpc/grpc.dart";
import "package:material_ui/material_ui.dart" hide Tab;

final _changed = Event<WorkspaceSnapshot>(debugLabel: "changed");
final _front = Event<bool>(debugLabel: "front");

WorkspaceSnapshot _with(
  Attention attention, {
  TabKind kind = TabKind.TAB_KIND_CLAUDE,
}) => WorkspaceSnapshot(
  projects: [
    Project(
      id: "p",
      tabs: [
        for (final id in ["open", "other"])
          Tab(id: id, projectId: "p", kind: kind, attention: attention),
      ],
    ),
  ],
  // This machine's own window, whatever it shows, is not the phone's.
  window: WindowLayout(focusedTab: "other"),
);

Transcript _said(String tab, {String suggestion = ""}) => Transcript.loaded(
  sequence: 1,
  state: ClaudeTabState(tabId: tab, suggestion: suggestion),
  items: const IListConst([]),
);

class _Workspace extends WorkspaceServiceBase {
  final seen = <String>[];

  @override
  Future<MarkSeenResponse> markSeen(
    ServiceCall call,
    MarkSeenRequest request,
  ) async {
    seen.addAll(request.tabIds);
    return MarkSeenResponse();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Claude extends ClaudeServiceBase {
  final asked = <String>[];

  @override
  Future<ListModelsResponse> listModels(
    ServiceCall call,
    ListModelsRequest request,
  ) async {
    asked.add(request.tabId);
    return ListModelsResponse(models: [Model(value: "m")]);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _until(bool Function() done) async {
  final deadline = DateTime.now().add(const Duration(seconds: 5));
  while (!done()) {
    if (DateTime.now().isAfter(deadline)) {
      fail("still waiting after 5 s");
    }
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

void main() {
  Future<(Scope, _Workspace, _Claude)> machine(WorkspaceSnapshot first) async {
    final service = _Workspace();
    final claude = _Claude();
    final server = Server.create(services: [service, claude]);
    await server.serve(address: "127.0.0.1", port: 0);
    // Not waited for: grpc's server can wait for ever on a connection cut
    // under it a moment before.
    addTearDown(() => server.shutdown().ignore());
    final scope = Scope(
      overrides: {
        desk.overrideWith(Desk.at("127.0.0.1", server.port ?? 0)),
        shownTabs.overrideWith(
          Store.accum((_) => const IListConst<String>([])),
        ),
        workspace.overrideWith(
          Store.accum((ctx) {
            ctx.on(_changed).set((next) => next);
            return first;
          }),
        ),
        windowFocused.overrideWith(
          Store.accum((ctx) {
            ctx.on(_front).set((front) => front);
            return true;
          }),
        ),
        transcripts.overrideWith(
          Store.accum(
            (_) => IMap({"open": _said("open"), "other": _said("other")}),
          ),
        ),
      },
    );
    addTearDown(scope.dispose);
    scope.read(phoneSeen);
    return (scope, service, claude);
  }

  const settle = Duration(milliseconds: 150);

  test("a tab opened on the phone is seen, and only that one, for as long as "
      "it is open and desk is in front", () async {
    final (scope, service, _) = await machine(_with(.ATTENTION_UNSEEN));
    await Future<void>.delayed(settle);
    expect(service.seen, isEmpty, reason: "nothing is open");
    await scope.fire(tabRead, "open").settled;
    await _until(() => service.seen.isNotEmpty);
    await scope.fire(_changed, _with(.ATTENTION_NONE)).settled;
    await Future<void>.delayed(settle);
    expect(service.seen, ["open"]);

    // A turn that finishes behind the lock screen is not read.
    await scope.fire(_front, false).settled;
    await scope.fire(_changed, _with(.ATTENTION_UNSEEN)).settled;
    await Future<void>.delayed(settle);
    expect(service.seen, ["open"]);
    await scope.fire(_front, true).settled;
    await _until(() => service.seen.length == 2);

    await scope.fire(_changed, _with(.ATTENTION_NONE)).settled;
    await scope.fire(tabLeft, "open").settled;
    await scope.fire(_changed, _with(.ATTENTION_UNSEEN)).settled;
    await Future<void>.delayed(settle);
    expect(service.seen, ["open", "open"], reason: "it was closed");
  });

  test("models are asked for only for the tab opened, though every tab's "
      "conversation is loaded", () async {
    final (scope, _, claude) = await machine(
      _with(.ATTENTION_NONE, kind: .TAB_KIND_AGENT),
    );
    scope.read(models);
    await Future<void>.delayed(settle);
    expect(claude.asked, isEmpty);
    await scope.fire(tabRead, "open").settled;
    await _until(() => scope.read(models)["open"]?.isNotEmpty ?? false);
    expect(claude.asked, ["open"]);
  });

  Future<Composer> pumpTab(WidgetTester tester) async {
    KeyHints.hide();
    addTearDown(KeyHints.show);
    final composer = Composer(
      field: TextEditingController(),
      focus: FocusNode(),
    );
    await tester.pumpWidget(
      Caffeine(
        scopeFactory: (_) => Scope(
          overrides: {
            workspace.overrideWith(Store.accum((_) => _with(.ATTENTION_NONE))),
            composers.overrideWith(
              Store.accum((_) => IMap({"open": composer})),
            ),
            transcripts.overrideWith(
              Store.accum(
                (_) =>
                    IMap({"open": _said("open", suggestion: "run the tests")}),
              ),
            ),
          },
        ),
        child: MaterialApp(
          home: Material(
            child: Column(
              children: [
                const Expanded(
                  child: Selectable(tab: "open", child: Text("What was said")),
                ),
                ComposerBox(entry: Tab(id: "open")),
              ],
            ),
          ),
        ),
      ),
    );
    return composer;
  }

  testWidgets("a tap on the conversation leaves the keyboard down; one on the "
      "input box brings it up", (tester) async {
    final composer = await pumpTab(tester);
    await tester.tap(find.text("What was said"));
    await tester.pump(const Duration(seconds: 1));
    expect(composer.focus.hasFocus, isFalse);
    expect(tester.testTextInput.isVisible, isFalse);
    await tester.tap(find.byType(TextField));
    await tester.pump(const Duration(seconds: 1));
    expect(composer.focus.hasFocus, isTrue);
  });

  testWidgets("the suggestion is taken with its button, which goes once "
      "there is text", (tester) async {
    final composer = await pumpTab(tester);
    final take = find.text(Glyph.check.char);
    expect(take, findsOneWidget);
    await tester.tap(take);
    await tester.pump();
    expect(composer.field.text, "run the tests");
    expect(take, findsNothing);
  });
}
