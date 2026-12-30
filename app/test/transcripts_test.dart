import "package:caffeine/caffeine.dart";
import "package:desk/claude/store/transcripts.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/gen/desk/v1/events.pb.dart" as wire;
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/link/store/link.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_test/flutter_test.dart";

final _tabAppeared = Event<String>(debugLabel: "tabAppeared");

WorkspaceSnapshot _with(
  List<String> tabs, {
  TabKind kind = TabKind.TAB_KIND_CLAUDE,
}) => WorkspaceSnapshot(
  projects: [
    Project(
      id: "p",
      name: "p",
      tabs: [
        for (final id in tabs)
          Tab(id: id, projectId: "p", name: id, kind: kind),
      ],
    ),
  ],
);

void main() {
  test("a tab that appears after connecting has its history asked for, "
      "though no window shows it (the phone)", () async {
    final asked = <String>[];
    final scope = Scope(
      overrides: {
        // The phone shows no window; derived stores over an overridden one
        // trip caffeine, so the window's tabs are given directly.
        shownTabs.overrideWith(
          Store.accum((_) => const IListConst<String>([])),
        ),
        workspace.overrideWith(
          Store.accum((ctx) {
            ctx
                .on(_tabAppeared)
                .set(
                  (id) => _with([
                    ...ctx.current.projects
                        .expand((p) => p.tabs)
                        .map((t) => t.id),
                    id,
                  ]),
                );
            return _with(const []);
          }),
        ),
      },
    );
    addTearDown(scope.dispose);
    final watcher = Store<bool>.accum((ctx) {
      void note(String id) => asked.add(id);
      ctx
        ..on(historyAhead).run(note)
        ..on(historyWanted).run(note);
      return true;
    });
    scope
      ..read(watcher)
      ..read(transcripts);
    await scope.fire(_tabAppeared, "seat").settled;
    await Future<void>.delayed(Duration.zero);
    expect(asked, contains("seat"));
  });

  test("a change of a conversation is told without reading all that was said "
      "to find whether it is one", () async {
    final scope = Scope(
      overrides: {
        shownTabs.overrideWith(
          Store.accum((_) => const IListConst<String>([])),
        ),
        workspace.overrideWith(Store.accum((_) => _with(const []))),
      },
    );
    addTearDown(scope.dispose);
    var told = 0;
    final listening = scope.stream(transcripts).listen((_) => told++);
    addTearDown(listening.cancel);
    // Only by what is in them could the second be known to change nothing, and
    // that took seconds with long conversations, for each word that came.
    for (var at = 1; at <= 2; at++) {
      final same = wire.Event(kind: .claudeState(ClaudeTabState(tabId: "a")));
      await scope.fire(incoming, same).settled;
      expect(told, at);
    }
  });

  test(
    "the tab a phone has open is asked for at once, not after the rest",
    () async {
      final now = <String>[];
      final scope = Scope(
        overrides: {
          shownTabs.overrideWith(
            Store.accum((_) => const IListConst<String>([])),
          ),
          workspace.overrideWith(Store.accum((_) => _with(["a", "b", "open"]))),
        },
      );
      addTearDown(scope.dispose);
      final watcher = Store<bool>.accum((ctx) {
        ctx.on(historyWanted).run(now.add);
        return true;
      });
      scope
        ..read(watcher)
        ..read(transcripts);
      await scope.fire(tabRead, "open").settled;
      await Future<void>.delayed(Duration.zero);
      expect(now, ["open"]);
    },
  );

  test("connecting never asks for an agent tab's history, which would start "
      "its agent; opening the tab does", () async {
    final asked = <String>[];
    final scope = Scope(
      overrides: {
        shownTabs.overrideWith(
          Store.accum((_) => const IListConst<String>([])),
        ),
        workspace.overrideWith(
          Store.accum((ctx) {
            ctx
                .on(_tabAppeared)
                .set((id) => _with(["kiro", id], kind: TabKind.TAB_KIND_AGENT));
            return _with(["kiro"], kind: TabKind.TAB_KIND_AGENT);
          }),
        ),
      },
    );
    addTearDown(scope.dispose);
    final watcher = Store<bool>.accum((ctx) {
      ctx
        ..on(historyAhead).run(asked.add)
        ..on(historyWanted).run(asked.add);
      return true;
    });
    scope
      ..read(watcher)
      ..read(transcripts);
    await scope.fire(linked, null).settled;
    await scope.fire(_tabAppeared, "seat").settled;
    await Future<void>.delayed(Duration.zero);
    expect(asked, isEmpty);
    await scope.fire(tabRead, "kiro").settled;
    await Future<void>.delayed(Duration.zero);
    expect(asked, ["kiro"]);
  });

  test("an agent tab whose deskd keeps its conversation is loaded ahead, as "
      "a Claude tab is", () async {
    final asked = <String>[];
    final scope = Scope(
      overrides: {
        shownTabs.overrideWith(
          Store.accum((_) => const IListConst<String>([])),
        ),
        workspace.overrideWith(
          Store.accum((_) {
            final now = _with(["kept", "not"], kind: TabKind.TAB_KIND_AGENT);
            now.projects.single.tabs.first.kept = true;
            return now;
          }),
        ),
      },
    );
    addTearDown(scope.dispose);
    final watcher = Store<bool>.accum((ctx) {
      ctx.on(historyAhead).run(asked.add);
      return true;
    });
    scope
      ..read(watcher)
      ..read(transcripts);
    await scope.fire(linked, null).settled;
    await Future<void>.delayed(Duration.zero);
    expect(asked, contains("kept"));
    expect(asked, isNot(contains("not")));
  });
}
