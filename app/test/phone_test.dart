import "dart:io";

import "package:caffeine/caffeine.dart";
import "package:desk/app/glyph.dart";
import "package:desk/app/theme.dart";
import "package:desk/attention/store/report.dart";
import "package:desk/attention/store/window_focus.dart";
import "package:desk/claude/model/image_source.dart";
import "package:desk/claude/model/transcript.dart";
import "package:desk/claude/store/actions.dart";
import "package:desk/claude/store/refused.dart";
import "package:desk/claude/store/transcripts.dart";
import "package:desk/claude/widget/claude_card.dart";
import "package:desk/claude/widget/composer_box.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/gen/desk/v1/status.pb.dart";
import "package:desk/gen/desk/v1/tabs.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/keyboard/model/key_hints.dart";
import "package:desk/link/model/link.dart";
import "package:desk/link/store/link.dart";
import "package:desk/machine/model/machine.dart";
import "package:desk/machine/store/machines.dart";
import "package:desk/machine/store/remote.dart";
import "package:desk/machine/store/screen.dart";
import "package:desk/phone/model/alert.dart";
import "package:desk/phone/model/apple_emoji.dart";
import "package:desk/phone/model/machine_list.dart";
import "package:desk/phone/phone_router.dart";
import "package:desk/phone/store/alerts.dart";
import "package:desk/phone/store/folds.dart";
import "package:desk/phone/widget/machine_section.dart";
import "package:desk/phone/widget/phone_app.dart";
import "package:desk/phone/widget/phone_home_screen.dart";
import "package:desk/shell/model/feed.dart";
import "package:desk/shell/store/shells.dart";
import "package:desk/status/store/status.dart";
import "package:desk/workspace/store/actions.dart";
import "package:desk/workspace/store/sessions.dart";
import "package:desk/workspace/store/tab_actions.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart" hide Tab;

Tab _tab(
  String id, {
  Attention attention = Attention.ATTENTION_NONE,
  bool hidden = false,
  TabKind kind = TabKind.TAB_KIND_CLAUDE,
}) => Tab(
  id: id,
  projectId: "mobile",
  name: "#$id · build",
  kind: kind,
  attention: attention,
  labels: {if (hidden) "hidden": "yes"}.entries,
);

WorkspaceSnapshot _snapshot(List<Tab> tabs) => WorkspaceSnapshot(
  projects: [Project(id: "mobile", name: "mobile", tabs: tabs)],
);

final _next = Event<WorkspaceSnapshot>(debugLabel: "next snapshot");

/// What the stores of a machine need that these tests do not look at.
Set<StoreOverride> get _quiet => {
  status.overrideWith(Store.accum((_) => StatusSnapshot())),
  models.overrideWith(
    Store.accum((_) => const IMapConst<String, IList<Model>>({})),
  ),
  sessions.overrideWith(
    Store.accum((_) => const IMapConst<String, IList<SessionSummary>>({})),
  ),
  refusedTabs.overrideWith(Store.accum((_) => const ISetConst<String>({}))),
  shells.overrideWith(Store.accum((_) => const IMapConst<String, Feed>({}))),
  windowFocused.overrideWith(Store.accum((_) => true)),
};

/// forge as the phone opens it: remote, its window moves going nowhere.
Scope _forge(
  WorkspaceSnapshot snapshot, {
  IMap<String, Transcript>? said,
  StatusSnapshot? limits,
  List<Object>? heard,
}) => Scope(
  overrides: {
    ..._quiet,
    if (heard != null) ...{
      workspaceActions.overrideWith(
        Store.accum((ctx) {
          ctx.on(projectAdded).run((folder) => heard.add(("added", folder)));
          return true;
        }),
      ),
      closingTab.overrideWith(
        Store.accum((ctx) {
          ctx.on(tabOpened).run((request) => heard.add(request));
          return null;
        }),
      ),
    },
    if (limits != null) status.overrideWith(Store.accum((_) => limits)),
    link.overrideWith(Store.accum((_) => const Link.up())),
    remoteMachine.overrideWith(Store.accum((_) => "forge")),
    deskWorkspace.overrideWith(
      Store.accum((ctx) {
        ctx.on(_next).set((next) => next);
        return snapshot;
      }),
    ),
    screen.overrideWith(
      Store.accum(
        (_) => Screen.remote(
          machine: "forge",
          toWindow: <T>(event, value) => Firing(Future<void>.value()),
        ),
      ),
    ),
    transcripts.overrideWith(
      Store.accum((_) => said ?? const IMapConst<String, Transcript>({})),
    ),
  },
);

final class _RealHttp extends HttpOverrides {}

final class _MemoryShelf implements FoldShelf {
  ISet<String>? saved;

  @override
  Future<ISet<String>?> read() async => saved;

  @override
  Future<void> write(ISet<String> folded) async => saved = folded;
}

Future<void> _phone(
  WidgetTester tester,
  Scope forge, {
  _MemoryShelf? shelf,
}) async {
  tester.view
    ..physicalSize = const Size(420, 900)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  addTearDown(forge.dispose);
  // As main.dart sets the phone up: the photo picker behind the composer.
  ImageSource.pick = () async => const [];
  addTearDown(() => ImageSource.pick = null);
  final app = Scope(
    overrides: {
      machines.overrideWith(
        Store.accum(
          (_) => IList<Machine>([Remote(name: "forge", scope: forge)]),
        ),
      ),
      foldShelf.overrideWith(Store.accum((_) => shelf ?? _MemoryShelf())),
    },
  );
  addTearDown(app.dispose);
  await tester.pumpWidget(
    Caffeine(
      scopeFactory: (_) => app,
      child: MaterialApp.router(
        theme: Brightness.dark.desk,
        routerConfig: PhoneRouter().config(),
        builder: (context, child) => PhoneMachines(
          child: PhoneFrame(child: child ?? const SizedBox.shrink()),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test("a tab alerts once, when it starts needing the owner; a hidden one "
      "and one that already waited never do", () {
    final before = _snapshot([
      _tab("1"),
      _tab("2", attention: Attention.ATTENTION_NEEDS_YOU),
      _tab("3"),
    ]);
    final after = _snapshot([
      _tab("1", attention: Attention.ATTENTION_NEEDS_YOU),
      _tab("2", attention: Attention.ATTENTION_NEEDS_YOU),
      _tab("3", attention: Attention.ATTENTION_NEEDS_YOU, hidden: true),
    ]);
    expect(
      newlyNeeding("forge", before.waiting, after).map((alert) => alert.tab),
      ["1"],
    );
    expect(newlyNeeding("forge", after.waiting, after), isEmpty);
  });

  test("the machine list reads back what was saved, and nothing that is "
      "not a list", () {
    final saved = machinesToJson(defaultMachines);
    expect(machinesFromJson(saved), defaultMachines);
    expect(machinesFromJson("[1, 2]"), isNull);
    expect(machinesFromJson("not json"), isNull);
  });

  test("a machine's alerts start from its first snapshot: what already "
      "waited stays quiet, what starts waiting alerts once", () async {
    final shown = <Alert>[];
    final forge = Scope(
      overrides: {
        remoteMachine.overrideWith(Store.accum((_) => "forge")),
        deskWorkspace.overrideWith(
          Store.accum((ctx) {
            ctx.on(_next).set((next) => next);
            return WorkspaceSnapshot();
          }),
        ),
        alertShown.overrideWith(
          Store.accum(
            (_) =>
                (alert) async => shown.add(alert),
          ),
        ),
      },
    );
    addTearDown(forge.dispose);
    forge.read(needingAlerts);
    await forge
        .fire(
          _next,
          _snapshot([_tab("1", attention: Attention.ATTENTION_NEEDS_YOU)]),
        )
        .settled;
    expect(shown, isEmpty);
    await forge
        .fire(
          _next,
          _snapshot([
            _tab("1", attention: Attention.ATTENTION_NEEDS_YOU),
            _tab("2", attention: Attention.ATTENTION_NEEDS_YOU),
          ]),
        )
        .settled;
    expect(shown.map((alert) => (alert.machine, alert.tab)), [("forge", "2")]);
  });

  testWidgets("the phone's home lists each machine's projects and the tabs "
      "the sidebar lists, with what needs the owner first", (tester) async {
    await _phone(
      tester,
      _forge(
        _snapshot([
          _tab("635", attention: Attention.ATTENTION_NEEDS_YOU),
          _tab("527"),
          _tab("509", hidden: true),
        ]),
      ),
    );
    expect(find.text("forge"), findsOneWidget);
    expect(find.text("mobile"), findsOneWidget);
    expect(find.text("#527 · build"), findsOneWidget);
    expect(find.text("#509 · build"), findsNothing);
    // Among what needs the owner, and not in its project meanwhile.
    expect(find.text("#635 · build"), findsOneWidget);
    expect(find.text("mobile · forge · needs you"), findsOneWidget);
  });

  testWidgets("a tab that a machine brings to the front, such as a fork, "
      "opens full screen once the machine lists it", (tester) async {
    final forge = _forge(_snapshot([_tab("1")]));
    await _phone(tester, forge);
    await tester
        .element(find.byType(PhoneHomeScreen))
        .fire(tabFocused, "@forge/mobile/2")
        .settled;
    await tester.pumpAndSettle();
    expect(find.byType(ClaudeCard), findsNothing);
    await forge.fire(_next, _snapshot([_tab("1"), _tab("2")])).settled;
    await tester.pumpAndSettle();
    expect(tester.widget<ClaudeCard>(find.byType(ClaudeCard)).tab.id, "2");
  });

  testWidgets("a tab opens full screen with its question and its composer, "
      "and back returns to the machines", (tester) async {
    final asked = Transcript.loaded(
      sequence: 1,
      state: ClaudeTabState(tabId: "635"),
      items: IList([
        Item(
          id: "q",
          content: .question(
            QuestionRequest(
              requestId: "q",
              questions: [
                Question(
                  question: "Raise the pods' minimum iOS?",
                  options: [
                    QuestionOption(label: "Yes"),
                    QuestionOption(label: "No"),
                  ],
                ),
              ],
            ),
          ),
        ),
      ]),
    );
    await _phone(
      tester,
      _forge(
        _snapshot([_tab("635", attention: Attention.ATTENTION_NEEDS_YOU)]),
        said: IMap({"635": asked}),
      ),
    );
    await tester.tap(find.text("mobile · forge · needs you"));
    await tester.pumpAndSettle();
    expect(find.text("CLAUDE ASKS"), findsOneWidget);
    expect(find.text("Yes"), findsOneWidget);
    expect(find.text("No"), findsOneWidget);
    expect(find.byType(EditableText), findsWidgets);
    // The phone's composer attaches images from the photo picker.
    expect(find.byTooltip("Attach images"), findsOneWidget);
    expect(find.text("mobile · forge · needs you"), findsNothing);
    // Android's back.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text("mobile · forge · needs you"), findsOneWidget);
  });

  test("on the phone a machine's scope reports nothing as seen, where on a "
      "Mac its tabs in the window are reported", () {
    Scope remoteOf({required bool local}) {
      final app = Scope(
        overrides: {
          localMachine.overrideWith(Store.accum((_) => local)),
          machineAddresses.overrideWith(
            Store.accum(
              (_) => const IMapConst<String, String>({"forge": "127.0.0.1:9"}),
            ),
          ),
        },
      );
      addTearDown(app.dispose);
      return app.read(machines).whereType<Remote>().single.scope;
    }

    expect(remoteOf(local: false).read(viewReport).windowFocused, isFalse);
    expect(remoteOf(local: true).read(viewReport).windowFocused, isTrue);
  });

  test("what a machine brings to the front reaches the phone's own scope", () {
    final app = Scope(
      overrides: {
        localMachine.overrideWith(Store.accum((_) => false)),
        machineAddresses.overrideWith(
          Store.accum(
            (_) => const IMapConst<String, String>({"forge": "127.0.0.1:9"}),
          ),
        ),
      },
    );
    addTearDown(app.dispose);
    final brought = <String>[];
    app.listen(tabFocused, brought.add);
    app
        .read(machines)
        .whereType<Remote>()
        .single
        .scope
        .read(screen)
        .fire(tabFocused, "@forge/p/t");
    expect(brought, ["@forge/p/t"]);
  });

  testWidgets("each machine is a card; a project is a folder that closes and "
      "opens again, remembered; each tab is an outlined card", (tester) async {
    final shelf = _MemoryShelf();
    await _phone(
      tester,
      _forge(_snapshot([_tab("527"), _tab("530")])),
      shelf: shelf,
    );
    final card = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(MachineSection),
            matching: find.byType(Container),
          )
          .first,
    );
    expect((card.decoration! as BoxDecoration).border, isNotNull);
    expect(find.byType(TabCardOutline), findsNWidgets(2));
    final outline = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(TabCardOutline).first,
            matching: find.byType(Container),
          )
          .first,
    );
    expect((outline.decoration! as BoxDecoration).border, isNotNull);

    await tester.tap(find.text("mobile"));
    await tester.pumpAndSettle();
    expect(find.byType(TabCardOutline), findsNothing);
    expect(shelf.saved, contains("forge/mobile"));

    await tester.tap(find.text("mobile"));
    await tester.pumpAndSettle();
    expect(find.byType(TabCardOutline), findsNWidgets(2));
    expect(shelf.saved, isNot(contains("forge/mobile")));
  });

  testWidgets("an open session fills the screen edge to edge, and its "
      "composer stays above the keyboard", (tester) async {
    await _phone(
      tester,
      _forge(
        _snapshot([_tab("635", attention: Attention.ATTENTION_NEEDS_YOU)]),
      ),
    );
    await tester.tap(find.text("mobile · forge · needs you"));
    await tester.pumpAndSettle();
    final session = tester.getRect(find.byType(ClaudeCard));
    expect(session.left, 0);
    expect(session.right, 420);
    final frame = tester.widget<AnimatedContainer>(
      find
          .descendant(
            of: find.byType(ClaudeCard),
            matching: find.byType(AnimatedContainer),
          )
          .first,
    );
    expect(
      (frame.decoration! as BoxDecoration).borderRadius,
      BorderRadius.zero,
    );

    tester.view.viewInsets = const FakeViewPadding(bottom: 320);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.byType(ComposerBox)).bottom,
      lessThanOrEqualTo(900 - 320),
    );
  });

  test("the Mac's emoji are fetched whole, and a download cut short carries "
      "on from where it stopped", () async {
    final font = List<int>.generate(100000, (i) => i % 251);
    var cut = true;
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) async {
      final range = request.headers.value(HttpHeaders.rangeHeader);
      final start = range == null
          ? 0
          : int.parse(range.substring(6, range.length - 1));
      final response = request.response;
      if (start > 0) {
        response
          ..statusCode = HttpStatus.partialContent
          ..headers.set(
            HttpHeaders.contentRangeHeader,
            "bytes $start-${font.length - 1}/${font.length}",
          );
      }
      response.contentLength = font.length - start;
      if (cut) {
        cut = false;
        // Headers for the whole font, then the connection drops part way.
        final socket = await response.detachSocket();
        socket.add(font.sublist(0, 40000));
        await socket.flush();
        socket.destroy();
        return;
      }
      response.add(font.sublist(start));
      await response.close();
    });
    final dir = await Directory.systemTemp.createTemp("emoji");
    addTearDown(() => dir.delete(recursive: true));
    final into = File("${dir.path}/apple-emoji.ttf");
    // The API port is the font port minus one.
    final address = "127.0.0.1:${server.port - 1}";
    // The test binding fakes HTTP; this one talks to the local server.
    Future<bool> fetch() => HttpOverrides.runWithHttpOverrides(
      () => AppleEmoji.fetch(address, into),
      _RealHttp(),
    );
    expect(await fetch(), isFalse);
    expect(into.existsSync(), isFalse);
    expect(File("${into.path}.part").lengthSync(), 40000);
    expect(await fetch(), isTrue);
    expect(into.readAsBytesSync(), font);
  });

  testWidgets("the phone hints at no keyboard shortcut: no ⌘, ⌥, ⌃ or Esc "
      "on its home or in a session mid-turn with a queued message", (
    tester,
  ) async {
    KeyHints.hide();
    addTearDown(KeyHints.show);
    final working = Transcript.loaded(
      sequence: 1,
      state: ClaudeTabState(
        tabId: "635",
        turn: TurnState.TURN_STATE_WORKING,
        queue: [QueuedMessage(id: "m", text: "then check the archive")],
      ),
      items: const IListConst([]),
    );
    await _phone(
      tester,
      _forge(
        _snapshot([_tab("635", attention: Attention.ATTENTION_NEEDS_YOU)]),
        said: IMap({"635": working}),
      ),
    );
    void noKeys() {
      final shown = [
        for (final widget in tester.allWidgets)
          switch (widget) {
            Text(:final data, :final textSpan) =>
              data ?? textSpan?.toPlainText() ?? "",
            RichText(:final text) => text.toPlainText(),
            Tooltip(:final message, :final richMessage) =>
              message ?? richMessage?.toPlainText() ?? "",
            _ => "",
          },
      ].join("\n");
      for (final key in ["⌘", "⌥", "⌃"]) {
        expect(shown, isNot(contains(key)), reason: key);
      }
      expect(
        shown,
        isNot(contains(RegExp(r"\besc\b", caseSensitive: false))),
        reason: "esc",
      );
    }

    noKeys();
    await tester.tap(find.text("mobile · forge · needs you"));
    await tester.pumpAndSettle();
    expect(find.text("Steer now"), findsOneWidget);
    noKeys();
  });

  testWidgets("each machine's card shows its limits; a machine that reports "
      "none shows none, not 0%", (tester) async {
    final week = StatusSnapshot(
      usage: Usage(
        known: true,
        windows: [
          UsageWindow(
            kind: "seven_day",
            label: "Weekly limit",
            utilization: 0.37,
          ),
        ],
      ),
    );
    await _phone(tester, _forge(_snapshot([_tab("527")]), limits: week));
    expect(find.text("Weekly"), findsOneWidget);
    expect(find.textContaining("37%"), findsOneWidget);
  });

  testWidgets("a machine with no limits, such as the work Mac on Kiro, shows "
      "no usage at all", (tester) async {
    await _phone(
      tester,
      _forge(_snapshot([_tab("527")]), limits: StatusSnapshot(usage: Usage())),
    );
    expect(find.text("Weekly"), findsNothing);
    expect(find.textContaining("%"), findsNothing);
    expect(find.text("not known yet"), findsNothing);
  });

  testWidgets("+ on a machine's card adds a project there by its folder "
      "path, in that machine's scope", (tester) async {
    final heard = <Object>[];
    final forge = _forge(_snapshot([_tab("527")]), heard: heard)
      ..read(workspaceActions)
      ..read(closingTab);
    await _phone(tester, forge);
    await tester.tap(
      find
          .descendant(
            of: find.byType(MachineSection),
            matching: find.byType(GlyphButton),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(find.text("Add a project on forge"), findsOneWidget);
    await tester.enterText(
      find.byType(TextField),
      "/var/lib/loop/projects/island",
    );
    await tester.tap(find.text("Add project"));
    await tester.pumpAndSettle();
    expect(heard, [("added", "/var/lib/loop/projects/island")]);
  });

  testWidgets("+ on a project folder opens a new Claude tab in it, off the "
      "Mac's screen", (tester) async {
    final heard = <Object>[];
    final forge = _forge(_snapshot([_tab("527")]), heard: heard)
      ..read(workspaceActions)
      ..read(closingTab);
    await _phone(tester, forge);
    await tester.tap(
      find
          .descendant(
            of: find.byType(ProjectFolder),
            matching: find.byType(GlyphButton),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(find.text("New tab in mobile"), findsOneWidget);
    await tester.tap(find.text("Claude"));
    await tester.pump();
    final request = heard.whereType<OpenRequest>().single;
    expect(request.projectId, "mobile");
    expect(request.what is OpenRequestWhatNewClaude, isTrue);
    expect(request.placement.where is PlacementWhereOffscreen, isTrue);
    // No new tab ever appears in this test: let the sheet's wait run out.
    await tester.pump(const Duration(seconds: 11));
  });
}
