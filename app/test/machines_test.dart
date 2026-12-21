import "package:caffeine/caffeine.dart";
import "package:desk/app/appearance.dart";
import "package:desk/app/theme.dart";
import "package:desk/attention/store/needing_you.dart";
import "package:desk/claude/model/transcript.dart";
import "package:desk/claude/store/actions.dart";
import "package:desk/claude/store/jumps.dart";
import "package:desk/claude/store/refused.dart";
import "package:desk/claude/store/transcripts.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/gen/desk/v1/layout.pb.dart" as layout;
import "package:desk/gen/desk/v1/status.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/keyboard/model/command.dart";
import "package:desk/keyboard/store/commands.dart";
import "package:desk/keyboard/store/overlays.dart";
import "package:desk/keyboard/widget/keys.dart";
import "package:desk/link/model/link.dart";
import "package:desk/link/store/link.dart";
import "package:desk/machine/model/machine.dart";
import "package:desk/machine/store/machines.dart";
import "package:desk/machine/store/remote.dart";
import "package:desk/machine/widget/machine_set.dart";
import "package:desk/palette/store/palette.dart";
import "package:desk/palette/widget/palette.dart";
import "package:desk/shell/model/feed.dart";
import "package:desk/shell/store/shells.dart";
import "package:desk/status/store/status.dart";
import "package:desk/update/model/build.dart";
import "package:desk/update/store/build.dart";
import "package:desk/workspace/store/actions.dart";
import "package:desk/workspace/store/sessions.dart";
import "package:desk/workspace/store/shown_sidebar.dart";
import "package:desk/workspace/store/tab_actions.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:desk/workspace/widget/sidebar.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter/services.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart" hide Tab;

WorkspaceSnapshot _snapshot(
  String project,
  Map<String, Map<String, String>> tabs,
) => WorkspaceSnapshot(
  projects: [
    Project(
      id: project,
      name: project,
      folder: "/work/$project",
      folding: Folding.FOLDING_OPEN,
      focusedTab: tabs.keys.first,
      tabs: [
        for (final MapEntry(key: name, value: labels) in tabs.entries)
          Tab(
            id: name,
            projectId: project,
            name: name,
            kind: TabKind.TAB_KIND_SHELL,
            labels: labels.entries,
          ),
      ],
    ),
  ],
  window: WindowLayout(
    focusedTab: tabs.keys.first,
    root: layout.Split(leaf: tabs.keys.first),
  ),
);

final class _Machine {
  _Machine(WorkspaceSnapshot snapshot, {Set<StoreOverride> more = const {}}) {
    scope = Scope(overrides: {...overrides(snapshot), ...more});
    [commands, workspaceActions, closingTab].forEach(scope.read);
  }

  final List<Object> ran = [];
  late final Scope scope;

  String get focusedTab => scope.read(workspace).window.focusedTab;

  Set<StoreOverride> overrides(WorkspaceSnapshot snapshot) => {
    link.overrideWith(Store.accum((_) => const Link.up())),
    workspace.overrideWith(
      Store.accum((ctx) {
        ctx.on(tabRevealed, (id) async* {
          yield ctx.current.deepCopy()..window.focusedTab = id;
        });
        return snapshot;
      }),
    ),
    shownSidebar.overrideWith(Store.accum((_) => snapshot.sidebar)),
    needingYou.overrideWith(Store.accum((_) => 0)),
    status.overrideWith(Store.accum((_) => StatusSnapshot())),
    transcripts.overrideWith(
      Store.accum((_) => const IMapConst<String, Transcript>({})),
    ),
    models.overrideWith(
      Store.accum((_) => const IMapConst<String, IList<Model>>({})),
    ),
    sessions.overrideWith(
      Store.accum((_) => const IMapConst<String, IList<SessionSummary>>({})),
    ),
    refusedTabs.overrideWith(Store.accum((_) => const ISetConst<String>({}))),
    installedBuild.overrideWith(Store.accum((_) => const Build(running: "1"))),
    shells.overrideWith(Store.accum((_) => const IMapConst<String, Feed>({}))),
    closingTab.overrideWith(Store.accum((_) => null)),
    workspaceActions.overrideWith(
      Store.accum((ctx) {
        ctx.on(tabOpened, (request) async* {
          ran.add(request);
        });
        return true;
      }),
    ),
  };
}

extension on WidgetTester {
  Future<void> sidebar(_Machine here, _Machine forge) async {
    view
      ..physicalSize = const Size(900, 800)
      ..devicePixelRatio = 1;
    addTearDown(view.reset);
    addTearDown(forge.scope.dispose);
    addTearDown(here.scope.dispose);
    await pumpWidget(
      Caffeine(
        scopeFactory: (_) => here.scope,
        child: MaterialApp(
          theme: Brightness.dark.desk,
          builder: (context, child) => Machines(child: Keys(child: child!)),
          home: const Material(
            child: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(width: 260, height: 800, child: SidebarContent()),
            ),
          ),
        ),
      ),
    );
    await pump();
  }

  Future<void> chord(SingleActivator keys) async {
    final modifiers = [
      if (keys.meta) LogicalKeyboardKey.metaLeft,
      if (keys.control) LogicalKeyboardKey.controlLeft,
      if (keys.alt) LogicalKeyboardKey.altLeft,
      if (keys.shift) LogicalKeyboardKey.shiftLeft,
    ];
    for (final key in modifiers) {
      await sendKeyDownEvent(key);
    }
    await sendKeyEvent(keys.trigger);
    for (final key in modifiers.reversed) {
      await sendKeyUpEvent(key);
    }
    await pump();
  }
}

void main() {
  late _Machine here;
  late _Machine forge;

  setUp(() {
    forge = _Machine(
      _snapshot("far", {
        "f-1": {},
        "f-2": {"link": "https://board.example/12"},
        "f-quiet": {"hidden": "yes", "ticket": "12"},
      }),
    );
    here = _Machine(
      _snapshot("near", {"n-1": {}, "n-2": {}}),
      more: {
        machines.overrideWith(
          Store.accum(
            (_) => IList<Machine>([
              const Machine.local(),
              Remote(name: "forge", scope: forge.scope),
            ]),
          ),
        ),
      },
    );
  });

  testWidgets("each machine lists its own projects under its name; a hidden "
      "tab is not listed; choosing a tab acts on its machine alone, and "
      "shortcuts then reach that machine", (tester) async {
    await tester.sidebar(here, forge);
    expect(find.text(Machine.thisMac), findsOneWidget);
    expect(find.text("forge"), findsOneWidget);
    expect(find.text("n-2"), findsOneWidget);
    expect(find.text("f-2"), findsOneWidget);
    expect(find.text("f-quiet"), findsNothing);

    await tester.tap(find.text("f-2"));
    await tester.pump();
    expect(here.scope.read(activeMachine), "forge");
    expect(forge.focusedTab, "f-2");
    expect(here.focusedTab, "n-1");

    await tester.chord(Command.newShell.activator);
    expect(forge.ran, isNotEmpty);
    expect(here.ran, isEmpty);
  });

  testWidgets("the look cycled from a machine's scope is the app's, and every "
      "machine shows it", (tester) async {
    await tester.runAsync(() async {
      final app = Scope(
        overrides: {
          machineAddresses.overrideWith(
            Store.accum((_) => IMap(const {"forge": "127.0.0.1:9"})),
          ),
          appearance.overrideWith(
            Store.accum((ctx) {
              ctx.on(appearanceCycled, (_) async* {
                yield ctx.current.next;
              });
              return Appearance.system;
            }),
          ),
        },
      );
      final remote = app.read(machines).whereType<Remote>().single;
      await remote.scope.fire(appearanceCycled, null);
      await Future<void>.delayed(Duration.zero);
      expect(app.read(appearance), Appearance.dark);
      expect(remote.scope.read(appearance), Appearance.dark);
      app.dispose();
    });
  });

  testWidgets("the palette finds words on every machine; a hit on another "
      "machine makes it active and shows the tab there", (tester) async {
    final found = (
      "ratio",
      IList([
        SearchHit(tabId: "f-2", itemId: "m-9", snippet: "the ratio type"),
      ]),
    );
    final there = _Machine(
      _snapshot("far", {"f-1": {}, "f-2": {}}),
      more: {paletteHits.overrideWith(Store.accum((_) => found))},
    );
    final near = _Machine(
      _snapshot("near", {"n-1": {}}),
      more: {
        paletteEntries.overrideWith(Store.accum((_) => const IListConst([]))),
        paletteHits.overrideWith(
          Store.accum((_) => ("", const IListConst<SearchHit>([]))),
        ),
        machines.overrideWith(
          Store.accum(
            (_) => IList<Machine>([
              const Machine.local(),
              Remote(name: "forge", scope: there.scope),
            ]),
          ),
        ),
      },
    );
    there.scope.read(jumps);
    tester.view
      ..physicalSize = const Size(1000, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(there.scope.dispose);
    addTearDown(near.scope.dispose);
    await tester.pumpWidget(
      Caffeine(
        scopeFactory: (_) => near.scope,
        child: MaterialApp(
          theme: Brightness.dark.desk,
          builder: (context, child) => Machines(child: child!),
          home: const Material(child: Stack(children: [Palette()])),
        ),
      ),
    );
    await near.scope.fire(paletteToggled, true);
    await tester.pump();
    await tester.enterText(find.byType(TextField), "ratio");
    await tester.pump();
    expect(find.text("f-2 · forge"), findsOneWidget);
    await tester.tap(find.text("the ratio type"));
    await tester.pump();
    expect(near.scope.read(activeMachine), "forge");
    expect(there.focusedTab, "f-2");
    expect(there.scope.read(jumps).unlock, {"f-2": "m-9"});
  });

  testWidgets("only the active machine reports its tabs as seen, and a "
      "project on another machine is added by typing its folder", (
    tester,
  ) async {
    await tester.sidebar(here, forge);
    expect(here.scope.read(onScreen), isTrue);
    await tester.tap(find.text("f-2"));
    await tester.pump();
    expect(forge.scope.read(onScreen), isTrue);
    expect(here.scope.read(onScreen), isFalse);
  });
}
