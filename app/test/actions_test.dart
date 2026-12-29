import "package:caffeine/caffeine.dart";
import "package:desk/app/menu_button.dart";
import "package:desk/app/menu_entry.dart";
import "package:desk/app/theme.dart";
import "package:desk/claude/model/transcript.dart";
import "package:desk/claude/store/actions.dart";
import "package:desk/claude/store/composers.dart";
import "package:desk/claude/store/refused.dart";
import "package:desk/claude/store/transcripts.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/gen/desk/v1/layout.pb.dart" as layout;
import "package:desk/gen/desk/v1/status.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/keyboard/model/command.dart";
import "package:desk/keyboard/store/commands.dart";
import "package:desk/keyboard/store/focus_follow.dart";
import "package:desk/keyboard/store/overlays.dart";
import "package:desk/keyboard/widget/keys.dart";
import "package:desk/keyboard/widget/shortcut_sheet.dart";
import "package:desk/keyboard/widget/tip.dart";
import "package:desk/link/model/link.dart";
import "package:desk/link/store/link.dart";
import "package:desk/palette/model/jump.dart";
import "package:desk/palette/store/palette.dart";
import "package:desk/shell/model/feed.dart";
import "package:desk/shell/store/shells.dart";
import "package:desk/status/store/status.dart";
import "package:desk/workspace/store/actions.dart";
import "package:desk/workspace/store/sessions.dart";
import "package:desk/workspace/store/shown_sidebar.dart";
import "package:desk/workspace/store/tab_actions.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:desk/workspace/widget/pane_actions.dart";
import "package:desk/workspace/widget/project_row.dart";
import "package:desk/workspace/widget/rename_field.dart";
import "package:desk/workspace/widget/sidebar.dart";
import "package:desk/workspace/widget/tab_card.dart";
import "package:desk/workspace/widget/window_screen.dart";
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
    ),
    Project(id: "q", name: "loop", folder: "/work/loop"),
  ],
  agents: [Agent(id: "opencode", name: "OpenCode", available: true)],
  window: WindowLayout(
    focusedTab: "a",
    root: layout.Split(
      node: .branch(
        layout.Branch(
          id: "ab",
          axis: layout.Axis.AXIS_ROW,
          ratio: 0.5,
          first: layout.Split(node: const .leaf("a")),
          second: layout.Split(node: const .leaf("b")),
        ),
      ),
    ),
  ),
);

final _moved = Event<WorkspaceSnapshot>(debugLabel: "moved");

class _Live extends StatelessWidget {
  const _Live({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    for (final store in [
      commands,
      workspaceActions,
      closingTab,
      focusFollower,
    ]) {
      context.state(store, listen: false);
    }
    return child;
  }
}

Set<StoreOverride> _overrides(List<Object> ran, [WorkspaceSnapshot? snapshot]) {
  void record(Object what) => ran.add(what);
  return {
    link.overrideWith(Store.accum((_) => const Link.up())),
    workspace.overrideWith(
      Store.accum((ctx) {
        ctx.on(_moved).set((next) => next);
        ctx
            .on(tabRevealed)
            .set((id) => ctx.current.deepCopy()..window.focusedTab = id);
        return snapshot ?? _snapshot;
      }),
    ),
    shownSidebar.overrideWith(Store.accum((_) => _snapshot.sidebar)),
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
    shells.overrideWith(Store.accum((_) => const IMapConst<String, Feed>({}))),
    closingTab.overrideWith(Store.accum((_) => null)),
    workspaceActions.overrideWith(
      Store.accum((ctx) {
        ctx
          ..on(tabOpened).run(record)
          ..on(tabClosed).run((id) => record(("tabClosed", id)))
          ..on(tabHidden).run((id) => record(("tabHidden", id)))
          ..on(tabZoomed).run((id) => record(("tabZoomed", id)))
          ..on(findOpened).run((id) => record(("findOpened", id)));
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
          builder: (context, child) => Keys(child: child!),
          home: const Material(
            child: _Live(
              child: Stack(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(width: 260, child: SidebarContent()),
                      Expanded(child: ShownTabs()),
                    ],
                  ),
                  ShortcutSheet(),
                ],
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

  /// Two clicks that far apart; a plain tap carries no time of its own.
  Future<void> clickTwice(Finder target, Duration apart) async {
    for (final at in [Duration.zero, apart]) {
      final mouse = await createGesture(kind: PointerDeviceKind.mouse);
      await mouse.down(getCenter(target), timeStamp: at);
      await mouse.up(timeStamp: at);
      await pump(apart);
    }
    await pumpAndSettle();
  }

  Future<void> doubleClick(Finder target) =>
      clickTwice(target, const Duration(milliseconds: 120));

  EditableText get renamed => widget<EditableText>(
    find.descendant(
      of: find.byType(RenameField),
      matching: find.byType(EditableText),
    ),
  );

  Finder tipFor(Command command, {Finder? within}) => find.descendant(
    of: within ?? find.byType(ShownTabs),
    matching: find.byWidgetPredicate(
      (widget) => widget is Tip && widget.commands.contains(command),
    ),
  );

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
  setUp(() => WidgetController.hitTestWarningShouldBeFatal = true);
  test("the palette offers every command but itself", () {
    final scope = Scope(
      overrides: {
        workspace.overrideWith(Store.accum((_) => _snapshot)),
        sessions.overrideWith(
          Store.accum(
            (_) => const IMapConst<String, IList<SessionSummary>>({}),
          ),
        ),
      },
    );
    addTearDown(scope.dispose);
    expect(
      scope
          .read(paletteEntries)
          .whereType<CommandJump>()
          .map((jump) => jump.command),
      Command.values.where((command) => command != Command.palette),
    );
  });

  testWidgets("a project has one button, and its menu opens a tab of each kind "
      "and renames, hides and removes the project", (tester) async {
    await tester.window([]);
    final menus = find.descendant(
      of: find.byType(ProjectRow).first,
      matching: find.byType(MenuButton),
    );
    expect(menus, findsOneWidget);
    final mouse = await tester.hover(menus);
    await tester.tap(menus);
    await tester.pumpAndSettle();
    expect(
      tester
          .widgetList<MenuEntry>(find.byType(MenuEntry))
          .map((entry) => (entry.child as Text).data),
      [
        "New Claude",
        "New shell",
        "New OpenCode",
        "Rename",
        "Hide all",
        "Remove",
      ],
    );
    await mouse.removePointer();
  });

  testWidgets("shortcuts work wherever the keyboard is, even on no field, "
      "and the sheet lists every command", (tester) async {
    await tester.window([]);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    await tester.chord(Command.shortcuts.activator);
    await tester.pump();
    expect(find.byType(ShortcutSheet), findsOneWidget);
    expect(find.text("Earlier prompts"), findsOneWidget);
    expect(ShortcutSheet.listed, Command.values.toSet());
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(find.text("Earlier prompts"), findsNothing);
  });

  testWidgets("hovering a control shows its short label and shortcut", (
    tester,
  ) async {
    await tester.window([]);
    await tester.hover(tester.tipFor(Command.zoomTab).first);
    await tester.pump(const Duration(milliseconds: 600));
    expect(
      find.textContaining("${Command.zoomTab.label}  ${Command.zoomTab.keys}"),
      findsOneWidget,
    );
  });

  testWidgets("a header button runs what its shortcut runs", (tester) async {
    final ran = <Object>[];
    await tester.window(ran);
    for (final command in const [Command.zoomTab, Command.hideTab]) {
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

  testWidgets("a zoomed tab fills the window and says Unzoom", (tester) async {
    final zoomed = _snapshot.deepCopy()..window.zoomedTab = "a";
    await tester.window([], zoomed);
    expect(find.byType(TabCard), findsOneWidget);
    for (final command in const [Command.zoomTab]) {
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

  testWidgets(
    "while a project or a tab is renamed, the arrows move its text cursor and "
    "Esc leaves the name as it was",
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
    (tester) async {
      await tester.window([]);
      for (final name in ["desk", "zsh"]) {
        await tester.tapAt(
          tester.getCenter(
            find.descendant(
              of: find.byType(SidebarContent),
              matching: find.text(name),
            ),
          ),
          buttons: kSecondaryButton,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text("Rename"));
        await tester.pumpAndSettle();
        final field = find.descendant(
          of: find.byType(RenameField),
          matching: find.byType(EditableText),
        );
        final text = tester.widget<EditableText>(field).controller;
        expect(text.text, name);
        expect(tester.widget<EditableText>(field).focusNode.hasFocus, isTrue);
        text.selection = TextSelection.collapsed(offset: text.text.length);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await tester.pump();
        expect(text.selection.baseOffset, text.text.length - 2);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        expect(text.selection.baseOffset, text.text.length - 1);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.byType(RenameField), findsNothing);
      }
    },
  );

  testWidgets("Control-Tab goes round the tabs of the split, and each one's "
      "input box takes the keyboard", (tester) async {
    final three = _snapshot.deepCopy();
    for (final tab in three.projects.first.tabs) {
      tab.kind = TabKind.TAB_KIND_CLAUDE;
    }
    three.window.root = layout.Split(
      node: .branch(
        layout.Branch(
          id: "a-bc",
          axis: layout.Axis.AXIS_ROW,
          ratio: 0.5,
          first: layout.Split(node: const .leaf("a")),
          second: layout.Split(
            node: .branch(
              layout.Branch(
                id: "bc",
                axis: layout.Axis.AXIS_COLUMN,
                ratio: 0.5,
                first: layout.Split(node: const .leaf("b")),
                second: layout.Split(node: const .leaf("c")),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.window([], three);
    final context = tester.element(find.byType(SidebarContent));
    String? typing() => context
        .state(composers, listen: false)
        .entries
        .where((entry) => entry.value.focus.hasFocus)
        .map((entry) => entry.key)
        .singleOrNull;
    for (final (command, tab) in const [
      (Command.focusNext, "b"),
      (Command.focusNext, "c"),
      (Command.focusNext, "a"),
      (Command.focusPrevious, "c"),
      (Command.focusPrevious, "b"),
    ]) {
      await tester.chord(command.activator);
      await tester.pump();
      expect(typing(), tab);
    }
  });

  testWidgets(
    "a double click renames a project, a tab, and a tab in its own header; "
    "two slow clicks do not",
    (tester) async {
      await tester.window([]);
      Finder within(Type place, String name) =>
          find.descendant(of: find.byType(place), matching: find.text(name));
      for (final (place, name) in [
        (SidebarContent, "desk"),
        (SidebarContent, "zsh"),
        (TabTitle, "focus"),
      ]) {
        final target = within(place, name);
        await tester.clickTwice(target, const Duration(seconds: 1));
        expect(find.byType(RenameField), findsNothing);

        await tester.doubleClick(target);
        expect(
          find.descendant(
            of: find.byType(place),
            matching: find.byType(RenameField),
          ),
          findsOneWidget,
        );
        expect(tester.renamed.controller.text, name);
        expect(tester.renamed.focusNode.hasFocus, isTrue);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
      }
    },
  );

  testWidgets("a tab that comes to the front while its name is edited "
      "takes the keyboard only after that", (tester) async {
    final before = _snapshot.deepCopy()..window.focusedTab = "b";
    await tester.window([], before);
    await tester.doubleClick(
      find.descendant(
        of: find.byType(SidebarContent),
        matching: find.text("focus"),
      ),
    );
    final context = tester.element(find.byType(SidebarContent))
      ..fire(_moved, _snapshot);
    await tester.pumpAndSettle();
    expect(tester.renamed.focusNode.hasFocus, isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(
      context.state(composers, listen: false)["a"]!.focus.hasFocus,
      isTrue,
    );
  });
}
