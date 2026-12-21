import "package:caffeine/caffeine.dart";
import "package:desk/app/theme.dart";
import "package:desk/attention/store/needing_you.dart";
import "package:desk/attention/store/report.dart";
import "package:desk/attention/store/window_focus.dart";
import "package:desk/claude/model/transcript.dart";
import "package:desk/claude/store/actions.dart";
import "package:desk/claude/store/refused.dart";
import "package:desk/claude/store/transcripts.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/gen/desk/v1/layout.pb.dart" as layout;
import "package:desk/gen/desk/v1/status.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/keyboard/model/command.dart";
import "package:desk/keyboard/store/commands.dart";
import "package:desk/keyboard/widget/keys.dart";
import "package:desk/link/model/link.dart";
import "package:desk/link/store/calls.dart";
import "package:desk/link/store/link.dart";
import "package:desk/machine/model/machine.dart";
import "package:desk/machine/model/remote_tab.dart";
import "package:desk/machine/store/machines.dart";
import "package:desk/machine/store/remote.dart";
import "package:desk/machine/store/screen.dart";
import "package:desk/machine/widget/folder_sheet.dart";
import "package:desk/machine/widget/machine_set.dart";
import "package:desk/machine/widget/remote_pane.dart";
import "package:desk/shell/model/feed.dart";
import "package:desk/shell/store/shells.dart";
import "package:desk/status/store/status.dart";
import "package:desk/update/model/build.dart";
import "package:desk/update/store/build.dart";
import "package:desk/workspace/model/shown.dart";
import "package:desk/workspace/store/actions.dart";
import "package:desk/workspace/store/sessions.dart";
import "package:desk/workspace/store/shown_sidebar.dart";
import "package:desk/workspace/store/tab_actions.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:desk/workspace/widget/sidebar.dart" show SidebarContent;
import "package:desk/workspace/widget/tab_card.dart";
import "package:desk/workspace/widget/window_screen.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter/services.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart" hide Tab;

Project _project(String id, List<String> tabs) => Project(
  id: id,
  name: id,
  folder: "/work/$id",
  folding: Folding.FOLDING_OPEN,
  focusedTab: tabs.first,
  tabs: [
    for (final tab in tabs)
      Tab(
        id: tab,
        projectId: id,
        name: tab,
        kind: TabKind.TAB_KIND_SHELL,
        labels: {if (tab.endsWith("quiet")) "hidden": "yes"}.entries,
      ),
  ],
);

layout.Split _beside(String first, String second) => layout.Split(
  branch: layout.Branch(
    id: "b",
    axis: layout.Axis.AXIS_ROW,
    ratio: 0.5,
    first: layout.Split(leaf: first),
    second: layout.Split(leaf: second),
  ),
);

const _forgeTab = "@forge/far/f-2";

/// What the stores of every machine need that these tests do not look at.
Set<StoreOverride> get _quiet => {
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
  windowFocused.overrideWith(Store.accum((_) => true)),
};

/// This Mac and forge wired as the app wires them: the window is this
/// Mac's, forge's moves of it arrive in this Mac's scope as remote leaves,
/// and the calls each makes to its deskd are recorded.
final class _Pair {
  _Pair({
    required WorkspaceSnapshot window,
    WorkspaceSnapshot? far,
    Link forgeLink = const Link.up(),
  }) {
    forge = Scope(
      overrides: {
        ..._quiet,
        link.overrideWith(Store.accum((_) => forgeLink)),
        remoteMachine.overrideWith(Store.accum((_) => "forge")),
        deskWorkspace.overrideWith(
          Store.accum(
            (_) =>
                far ??
                WorkspaceSnapshot(
                  projects: [
                    _project("far", ["f-1", "f-2", "f-quiet"]),
                  ],
                ),
          ),
        ),
        screen.overrideWith(
          Store.accum(
            (_) => Screen.remote(
              machine: "forge",
              toWindow: <T>(event, value) => here.fire(event, value),
            ),
          ),
        ),
        fault.overrideWith(
          Store.accum((ctx) {
            ctx.on(call, (request) async* {
              forgeCalls.add(request.what);
            });
            return null;
          }),
        ),
      },
    );
    here = Scope(
      overrides: {
        ..._quiet,
        link.overrideWith(Store.accum((_) => const Link.up())),
        shownSidebar.overrideWith(Store.accum((_) => window.sidebar)),
        machines.overrideWith(
          Store.accum(
            (_) => IList<Machine>([
              const Machine.local(),
              Remote(name: "forge", scope: forge),
            ]),
          ),
        ),
        workspace.overrideWith(
          Store.accum((ctx) {
            WorkspaceSnapshot focus(String leaf) =>
                ctx.current.deepCopy()..window.focusedTab = leaf;
            ctx
              ..on(tabRevealed, (leaf) async* {
                yield focus(leaf);
              })
              ..on(tabFocused, (leaf) async* {
                yield focus(leaf);
              });
            return window;
          }),
        ),
        closingTab.overrideWith(
          Store.accum((ctx) {
            void moved(Object move) => moves.add(move);
            ctx
              ..on(tabFocused, (leaf) async* {
                moved(("focus", leaf));
              })
              ..on(tabSplit, (split) async* {
                moved(("split", split.$1, split.$2));
              })
              ..on(tabUnsplit, (leaf) async* {
                moved(("unsplit", leaf));
              })
              ..on(tabHidden, (leaf) async* {
                moved(("hide", leaf));
              });
            return null;
          }),
        ),
        workspaceActions.overrideWith(
          Store.accum((ctx) {
            ctx.on(sidebarSet, (sidebar) async* {
              moves.add(("sidebar", sidebar.foldedMachines.join(",")));
            });
            return true;
          }),
        ),
        fault.overrideWith(
          Store.accum((ctx) {
            ctx.on(call, (request) async* {
              hereCalls.add(request.what);
            });
            return null;
          }),
        ),
      },
    );
    [
      workspace,
      commands,
      closingTab,
      workspaceActions,
      screenWindow,
      screenTidy,
      viewReport,
    ].forEach(forge.read);
    [commands, screenFeed, closingTab, workspaceActions].forEach(here.read);
  }

  late final Scope here;
  late final Scope forge;
  final List<Object> moves = [];
  final List<String> forgeCalls = [];
  final List<String> hereCalls = [];

  String get focused => here.read(workspace).window.focusedTab;
}

extension on WidgetTester {
  Future<void> window(_Pair pair) async {
    view
      ..physicalSize = const Size(1200, 800)
      ..devicePixelRatio = 1;
    addTearDown(view.reset);
    addTearDown(pair.forge.dispose);
    addTearDown(pair.here.dispose);
    // A fresh tree: Caffeine takes its scope once, when first built.
    await pumpWidget(const SizedBox());
    await pumpWidget(
      Caffeine(
        scopeFactory: (_) => pair.here,
        child: MaterialApp(
          theme: Brightness.dark.desk,
          builder: (context, child) => Machines(child: Keys(child: child!)),
          home: const Material(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(width: 260, child: SidebarContent()),
                Expanded(child: ShownTabs()),
              ],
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

WorkspaceSnapshot _window({List<String> folded = const []}) =>
    WorkspaceSnapshot(
      projects: [
        _project("near", ["n-1", "n-2"]),
      ],
      window: WindowLayout(
        focusedTab: _forgeTab,
        root: _beside("n-1", _forgeTab),
      ),
      sidebar: Sidebar(foldedMachines: folded),
    );

void main() {
  test("a remote leaf names its machine, project and tab, whatever the "
      "machine is called, and never a tab of this Mac", () {
    for (final machine in ["forge", "work Mac", "a/b", "@"]) {
      final remote = (machine: machine, project: "p-1", tab: "t-1");
      expect(remoteTabOf(remote.leaf), remote);
    }
    for (final leaf in ["t-1", "", "@", "@forge/t-1", "@/p/t", "@m//t"]) {
      expect(remoteTabOf(leaf), isNull, reason: leaf);
    }
  });

  testWidgets("one split holds tabs of two machines: each machine draws its "
      "own tab, knows it is focused and reports only it as seen", (
    tester,
  ) async {
    final pair = _Pair(window: _window());
    await tester.window(pair);
    expect(find.byType(TabCard), findsNWidgets(2));
    expect(find.byType(RemotePane), findsOneWidget);
    final seen = pair.forge.read(workspace);
    expect(seen.window.focusedTab, "f-2");
    expect(seen.project("far")?.focusedTab, "f-2");
    expect(pair.forge.read(viewReport).shownTabIds, ["f-2"]);
    expect(find.text("PROJECTS"), findsNothing);
  });

  testWidgets("Ctrl+Tab moves the focus across machines in this Mac's window; "
      "a tab command acts on the focused tab's machine and puts a new tab "
      "in the window from there", (tester) async {
    final pair = _Pair(window: _window());
    await tester.window(pair);

    await tester.chord(Command.newShell.activator);
    expect(pair.forgeCalls, contains("open the tab"));
    expect(pair.hereCalls, isEmpty);

    await tester.chord(Command.focusNext.activator);
    expect(pair.focused, "n-1");
    await tester.pump();
    expect(pair.forge.read(workspace).window.focusedTab, "n-1");
    await tester.chord(Command.focusNext.activator);
    expect(pair.focused, _forgeTab);
  });

  testWidgets("choosing another machine's tab in the sidebar shows it in this "
      "Mac's window; dragging it onto a tab of this Mac splits them", (
    tester,
  ) async {
    final pair = _Pair(window: _window());
    await tester.window(pair);

    await tester.tap(find.text("f-1").first);
    await tester.pump();
    expect(pair.moves, contains(("focus", "@forge/far/f-1")));
    // forge's own window never moves: only this Mac's window shows the tab.
    expect(pair.forgeCalls, isNot(contains("focus the tab")));
    expect(pair.focused, "@forge/far/f-1");
    await tester.pump(const Duration(seconds: 1));

    final row = tester.getCenter(find.text("f-1").first);
    final pane = tester.getRect(find.byType(TabCard).first);
    await tester.timedDragFrom(
      row,
      Offset(pane.left + 20, pane.center.dy) - row,
      const Duration(milliseconds: 400),
    );
    await tester.pump();
    expect(pair.moves, contains(("split", "@forge/far/f-1", "n-1")));
  });

  testWidgets("adding a project on another machine shows its folder sheet, "
      "laid out over the window", (tester) async {
    final pair = _Pair(window: _window());
    tester.view
      ..physicalSize = const Size(1200, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(pair.forge.dispose);
    addTearDown(pair.here.dispose);
    // The window's own layering: every machine's sheet over the whole window.
    await tester.pumpWidget(
      Caffeine(
        scopeFactory: (_) => pair.here,
        child: MaterialApp(
          theme: Brightness.dark.desk,
          builder: (context, child) => Machines(child: child!),
          home: const Material(
            child: Stack(
              children: [
                SizedBox.expand(),
                OnEach(child: FolderSheet()),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    await pair.forge.fire(folderAsked, true);
    await tester.pump();
    final field = find.widgetWithText(TextField, "Folder on forge");
    expect(field, findsOneWidget);
    expect(tester.getSize(field).width, greaterThan(100));
  });

  testWidgets("machines are folders in the sidebar, folded and opened in "
      "this Mac's window", (tester) async {
    final open = _Pair(window: _window());
    await tester.window(open);
    expect(find.text(Machine.thisMac), findsOneWidget);
    expect(find.text("n-2"), findsOneWidget);
    expect(find.text("f-1"), findsWidgets);
    expect(find.text("f-quiet"), findsNothing);
    await tester.tap(find.text("forge"));
    await tester.pump();
    expect(open.moves, contains(("sidebar", "forge")));

    final folded = _Pair(window: _window(folded: ["forge"]));
    await tester.window(folded);
    expect(find.text("forge"), findsOneWidget);
    expect(find.text("n-2"), findsOneWidget);
    expect(find.text("f-1"), findsNothing);
    await tester.tap(find.text("forge"));
    await tester.pump();
    expect(folded.moves, contains(("sidebar", "")));
  });

  testWidgets("an offline machine's pane says so and keeps its place; a tab "
      "closed on its machine leaves the window", (tester) async {
    final offline = _Pair(
      window: _window(),
      forgeLink: Link.down(
        reason: "unreachable",
        detail: "",
        retryAt: DateTime.now(),
        since: DateTime.now(),
      ),
    );
    await tester.window(offline);
    expect(find.textContaining("is offline since"), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    expect(offline.moves, isEmpty);

    final closed = _Pair(
      window: _window(),
      far: WorkspaceSnapshot(
        projects: [
          _project("far", ["f-1"]),
        ],
      ),
    );
    await tester.window(closed);
    await tester.pump(const Duration(seconds: 4));
    expect(closed.moves, contains(("unsplit", _forgeTab)));
  });
}
