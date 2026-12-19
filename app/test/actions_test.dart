import "package:caffeine/caffeine.dart";
import "package:desk/app/menu_button.dart";
import "package:desk/app/theme.dart";
import "package:desk/attention/store/needing_you.dart";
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
import "package:desk/keyboard/store/overlays.dart";
import "package:desk/keyboard/widget/keys.dart";
import "package:desk/keyboard/widget/keystroke.dart";
import "package:desk/keyboard/widget/tip.dart";
import "package:desk/link/model/link.dart";
import "package:desk/link/store/link.dart";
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
import "package:desk/workspace/widget/project_card.dart";
import "package:desk/workspace/widget/sidebar.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter/gestures.dart";
import "package:flutter/services.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart" hide Tab;

final _snapshot = WorkspaceSnapshot(
  projects: [
    Project(
      id: "p",
      name: "desk",
      folder: "/work/desk",
      focusedTab: "a",
      tabs: [
        Tab(
          id: "a",
          projectId: "p",
          name: "focus",
          kind: TabKind.TAB_KIND_CLAUDE,
        ),
        Tab(id: "b", projectId: "p", name: "zsh", kind: TabKind.TAB_KIND_SHELL),
        Tab(
          id: "c",
          projectId: "p",
          name: "logs",
          kind: TabKind.TAB_KIND_SHELL,
        ),
      ],
      splits: [
        layout.Split(
          branch: layout.Branch(
            id: "ab",
            axis: layout.Axis.AXIS_ROW,
            ratio: 0.5,
            first: layout.Split(leaf: "a"),
            second: layout.Split(leaf: "b"),
          ),
        ),
      ],
    ),
    Project(id: "q", name: "loop", folder: "/work/loop"),
  ],
  agents: [Agent(id: "opencode", name: "OpenCode", available: true)],
  window: WindowLayout(
    focusedProject: "p",
    root: layout.Split(leaf: "p"),
  ),
);

class _Live extends StatelessWidget {
  const _Live({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    for (final store in [commands, workspaceActions, closingTab]) {
      context.state(store, listen: false);
    }
    return child;
  }
}

Set<StoreOverride> _overrides(
  List<Object> ran, [
  WorkspaceSnapshot? snapshot,
]) {
  void record(Object what) => ran.add(what);
  return {
    link.overrideWith(Store.accum((_) => const Link.up())),
    workspace.overrideWith(Store.accum((_) => snapshot ?? _snapshot)),
    shownSidebar.overrideWith(Store.accum((_) => _snapshot.sidebar)),
    needingYou.overrideWith(Store.accum((_) => 2)),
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
        ctx
          ..on(projectPlaced, (request) async* {
            record(request);
          })
          ..on(cardClosed, (id) async* {
            record(("cardClosed", id));
          })
          ..on(cardZoomed, (id) async* {
            record(("cardZoomed", id));
          })
          ..on(tabOpened, (request) async* {
            record(request);
          })
          ..on(tabClosed, (id) async* {
            record(("tabClosed", id));
          })
          ..on(tabHidden, (id) async* {
            record(("tabHidden", id));
          })
          ..on(tabZoomed, (id) async* {
            record(("tabZoomed", id));
          })
          ..on(findOpened, (id) async* {
            record(("findOpened", id));
          });
        return true;
      }),
    ),
  };
}

extension on WidgetTester {
  Future<void> window(List<Object> ran, [WorkspaceSnapshot? snapshot]) async {
    view
      ..physicalSize = const Size(1400, 800)
      ..devicePixelRatio = 1;
    addTearDown(view.reset);
    await pumpWidget(
      Caffeine(
        scopeFactory: (_) => Scope(overrides: _overrides(ran, snapshot)),
        child: MaterialApp(
          theme: Brightness.dark.desk,
          home: const Material(
            child: _Live(
              child: Keys(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(width: 260, child: SidebarContent()),
                    Expanded(child: ProjectCard(projectId: "p")),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await pump();
  }

  Future<TestGesture> hover(Finder target) async {
    final mouse = await createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(getCenter(target));
    await pump(const Duration(milliseconds: 200));
    return mouse;
  }

  Finder tipFor(Command command, {Finder? within}) => find.descendant(
    of: within ?? find.byType(ProjectCard),
    matching: find.byWidgetPredicate(
      (widget) => widget is Tip && widget.commands.contains(command),
    ),
  );

  Set<Command> taught() => {
    for (final tip in widgetList<Tip>(find.byType(Tip))) ...tip.commands,
    for (final key in widgetList<Keystroke>(find.byType(Keystroke)))
      key.command,
  };

  Future<void> chord(SingleActivator keys) async {
    final modifiers = [
      if (keys.meta) LogicalKeyboardKey.metaLeft,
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
  setUp(() => WidgetController.hitTestWarningShouldBeFatal = true);
  testWidgets("every command is reachable from a control or a menu entry", (
    tester,
  ) async {
    await tester.window([]);
    final seen = tester.taught();
    final menus = find.byType(MenuButton);
    for (var index = 0; index < menus.evaluate().length; index++) {
      final button = menus.at(index);
      final mouse = await tester.hover(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      seen.addAll(tester.taught());
      await tester.tapAt(const Offset(700, 790));
      await tester.pumpAndSettle();
      await mouse.removePointer();
    }
    expect(Command.values.toSet().difference(seen), isEmpty);
  });

  testWidgets("hovering a control shows its short label and shortcut", (
    tester,
  ) async {
    await tester.window([]);
    await tester.hover(tester.tipFor(Command.zoomCard));
    await tester.pump(const Duration(milliseconds: 600));
    expect(
      find.textContaining(
        "${Command.zoomCard.label}  ${Command.zoomCard.keys}",
      ),
      findsOneWidget,
    );
  });

  testWidgets("a header button runs what its shortcut runs", (tester) async {
    final ran = <Object>[];
    await tester.window(ran);
    for (final command in const [
      Command.cardRight,
      Command.cardBelow,
      Command.zoomCard,
      Command.closeCard,
      Command.find,
      Command.zoomTab,
      Command.hideTab,
    ]) {
      ran.clear();
      await tester.chord(command.activator);
      final byKey = [...ran];
      ran.clear();
      final tip = tester.tipFor(command).first;
      final mouse = await tester.hover(tip);
      await tester.tap(tip);
      await tester.pump();
      await mouse.removePointer();
      expect(byKey, isNotEmpty, reason: command.label);
      expect(ran, byKey, reason: command.label);
    }
  });

  testWidgets(
    "in the sidebar a tab on screen hides and a tab off screen closes",
    (tester) async {
      final ran = <Object>[];
      await tester.window(ran);
      final sidebar = find.byType(SidebarContent);
      for (final (command, id) in const [
        (Command.hideTab, "tabHidden"),
        (Command.closeTab, "tabClosed"),
      ]) {
        ran.clear();
        final tips = tester.tipFor(command, within: sidebar);
        expect(tips, findsNWidgets(command == Command.hideTab ? 2 : 1));
        final mouse = await tester.hover(tips.last);
        await tester.tap(tips.last);
        await tester.pump();
        await mouse.removePointer();
        expect(ran, [(id, command == Command.hideTab ? "b" : "c")]);
      }
    },
  );

  testWidgets("a zoomed card and tab say Unzoom", (tester) async {
    final zoomed = _snapshot.deepCopy()..window.zoomedProject = "p";
    zoomed.projects.first.zoomedTab = "a";
    await tester.window([], zoomed);
    for (final command in const [Command.zoomCard, Command.zoomTab]) {
      final mouse = await tester.hover(
        find.byWidgetPredicate(
          (widget) =>
              widget is Tip &&
              widget.hints.any((hint) => hint.keys == command.keys),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));
      expect(
        find.textContaining("Unzoom  ${command.keys}"),
        findsOneWidget,
        reason: command.label,
      );
      await mouse.removePointer();
      await tester.pumpAndSettle();
    }
  });
}
