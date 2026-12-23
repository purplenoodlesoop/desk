import "dart:async";

import "package:caffeine/caffeine.dart";
import "package:desk/claude/model/transcript.dart";
import "package:desk/claude/store/jumps.dart";
import "package:desk/claude/store/transcripts.dart";
import "package:desk/claude/widget/loading_note.dart";
import "package:desk/claude/widget/tool_call.dart";
import "package:desk/gen/desk/v1/claude.pbgrpc.dart";
import "package:desk/gen/desk/v1/events.pb.dart" as wire;
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/keyboard/store/overlays.dart";
import "package:desk/link/store/desk.dart";
import "package:desk/link/store/link.dart";
import "package:desk/machine/store/remote.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:fixnum/fixnum.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:flutter_test/flutter_test.dart";
import "package:grpc/grpc.dart";
import "package:material_ui/material_ui.dart" hide Tab;
import "package:protobuf/well_known_types/google/protobuf/timestamp.pb.dart";

/// Ten turns of a prompt and a reply, two turns a page.
final _all = [
  for (var at = 0; at < 20; at++)
    Item(
      id: "$at",
      at: Timestamp(seconds: Int64(1000 + at)),
      userText: at.isEven ? "prompt $at" : null,
      assistantText: at.isOdd ? "reply $at" : null,
    ),
];

class _Claude extends ClaudeServiceBase {
  _Claude(this._failures);

  final asked = <HistoryRequest>[];
  int _failures;

  @override
  Future<HistoryResponse> history(
    ServiceCall call,
    HistoryRequest request,
  ) async {
    asked.add(request);
    if (_failures > 0) {
      _failures--;
      throw const GrpcError.deadlineExceeded();
    }
    final end = request.before.isEmpty ? 20 : int.parse(request.before);
    final start = end - 4;
    return HistoryResponse(
      items: _all.sublist(start, end),
      state: ClaudeTabState(tabId: request.tabId),
      sequence: Int64(5),
      earlier: start > 0,
    );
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
  Future<(Scope, _Claude)> machine({int failures = 0}) async {
    final claude = _Claude(failures);
    final server = Server.create(services: [claude]);
    await server.serve(address: "127.0.0.1", port: 0);
    addTearDown(() => server.shutdown().ignore());
    final scope = Scope(
      overrides: {
        desk.overrideWith(Desk.at("127.0.0.1", server.port ?? 0)),
        remoteMachine.overrideWith(Store.accum((_) => "this Mac")),
        loadAgain.overrideWith(
          Store.accum((_) => const Duration(milliseconds: 50)),
        ),
        shownTabs.overrideWith(
          Store.accum((_) => const IListConst<String>([])),
        ),
        workspace.overrideWith(
          Store.accum(
            (_) => WorkspaceSnapshot(
              projects: [
                Project(
                  id: "p",
                  tabs: [
                    Tab(id: "t", projectId: "p", kind: TabKind.TAB_KIND_CLAUDE),
                  ],
                ),
              ],
            ),
          ),
        ),
      },
    );
    addTearDown(scope.dispose);
    scope.read(transcripts);
    return (scope, claude);
  }

  IList<String> ids(Scope scope) => switch (scope.read(transcripts)["t"]) {
    Loaded(:final items) => items.map((item) => item.id).toIList(),
    _ => const IListConst([]),
  };

  List<String> from(int first) => [for (var at = first; at < 20; at++) "$at"];

  test("a tab opens with its last turns and gets the ones before as they are "
      "wanted, each page once, in order", () async {
    final (scope, claude) = await machine();
    await scope.fire(tabRead, "t");
    await _until(() => ids(scope).isNotEmpty);
    expect(ids(scope), from(16));
    expect(claude.asked.single.brief, isTrue, reason: "over a network");

    unawaited(scope.fire(earlierWanted, "t"));
    unawaited(scope.fire(earlierWanted, "t"));
    await _until(() => ids(scope).length == 8);
    expect(ids(scope), from(12));
    expect(claude.asked.map((asked) => asked.before), ["", "16"]);

    // What changes further back comes with its own page, not at the end.
    void item(int sequence, Item item) => unawaited(
      scope.fire(
        incoming,
        wire.Event(
          sequence: Int64(sequence),
          item: wire.ItemChanged(tabId: "t", item: item),
        ),
      ),
    );
    item(6, _all[3].deepCopy()..assistantText = "changed");
    item(
      7,
      Item(
        id: "new",
        at: Timestamp(seconds: Int64(2000)),
      ),
    );
    await _until(() => ids(scope).contains("new"));
    expect(ids(scope), [...from(12), "new"]);
  });

  test("what is looked for further back is loaded: a found message, and all "
      "of it for a search", () async {
    final (scope, _) = await machine();
    await scope.fire(tabRead, "t");
    await _until(() => ids(scope).isNotEmpty);
    await scope.fire(jumpWanted, ("t", "9"));
    await _until(() => ids(scope).contains("9"));
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(ids(scope), from(8), reason: "no further than the message");
    await scope.fire(jumpDone, "t");
    await scope.fire(findTyped, ("t", "prompt"));
    await _until(() => ids(scope).length == 20);
    expect(ids(scope), from(0));
  });

  test("a load that fails says so and is tried again until the open tab is "
      "there", () async {
    final (scope, claude) = await machine(failures: 2);
    final failed = <bool>[];
    final watcher = Store<bool>.accum((ctx) {
      ctx.on(transcripts, (all) async* {
        if (all["t"] case Unloaded(failed: true)) {
          failed.add(true);
        }
      });
      return true;
    });
    scope.read(watcher);
    await scope.fire(tabRead, "t");
    await _until(() => ids(scope).isNotEmpty);
    expect(failed, isNotEmpty);
    expect(claude.asked.length, 3);
  });

  testWidgets("a conversation on its way says it is loading, a failed one "
      "that it is tried again: never an empty tab", (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: LoadingNote(failed: false)),
    );
    expect(find.text("Loading…"), findsNothing, reason: "too soon to say");
    await tester.pump(LoadingNote.patience);
    expect(find.text("Loading…"), findsOneWidget);
    await tester.pumpWidget(const MaterialApp(home: LoadingNote(failed: true)));
    expect(find.textContaining("Trying again"), findsOneWidget);
  });

  testWidgets("a trimmed tool call is asked for when it is opened, not "
      "before", (tester) async {
    final wanted = <(String, String)>[];
    final watcher = Store<bool>.accum((ctx) {
      ctx.on(insideWanted, (what) async* {
        wanted.add(what);
      });
      return true;
    });
    await tester.pumpWidget(
      Caffeine(
        scopeFactory: (_) => Scope()..read(watcher),
        child: MaterialApp(
          home: Material(
            child: ToolCallView(
              tab: "t",
              call: ToolCall(toolUseId: "c", name: "Bash", trimmed: true),
              family: const IListConst([]),
            ),
          ),
        ),
      ),
    );
    expect(wanted, isEmpty);
    await tester.tap(find.textContaining("Bash"));
    await tester.pumpAndSettle();
    expect(wanted, [("t", "c")]);
  });
}
