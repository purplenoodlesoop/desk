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
import "package:desk/gen/desk/v1/status.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/link/model/link.dart";
import "package:desk/link/store/link.dart";
import "package:desk/machine/model/machine.dart";
import "package:desk/machine/store/machines.dart";
import "package:desk/machine/store/remote.dart";
import "package:desk/machine/store/screen.dart";
import "package:desk/phone/model/alert.dart";
import "package:desk/phone/model/machine_list.dart";
import "package:desk/phone/model/phone_update.dart";
import "package:desk/phone/phone_router.dart";
import "package:desk/phone/store/alerts.dart";
import "package:desk/phone/store/update.dart";
import "package:desk/phone/widget/phone_app.dart";
import "package:desk/shell/model/feed.dart";
import "package:desk/shell/store/shells.dart";
import "package:desk/status/store/status.dart";
import "package:desk/update/model/build.dart";
import "package:desk/update/store/build.dart";
import "package:desk/workspace/store/sessions.dart";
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
  needingYou.overrideWith(Store.accum((_) => 0)),
  status.overrideWith(Store.accum((_) => StatusSnapshot())),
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

/// forge as the phone opens it: remote, its window moves going nowhere.
Scope _forge(WorkspaceSnapshot snapshot, {IMap<String, Transcript>? said}) =>
    Scope(
      overrides: {
        ..._quiet,
        link.overrideWith(Store.accum((_) => const Link.up())),
        remoteMachine.overrideWith(Store.accum((_) => "forge")),
        deskWorkspace.overrideWith(
          Store.accum((ctx) {
            ctx.on(_next, (next) async* {
              yield next;
            });
            return snapshot;
          }),
        ),
        screen.overrideWith(
          Store.accum(
            (_) => Screen.remote(
              machine: "forge",
              toWindow: <T>(event, value) => Future.value(),
            ),
          ),
        ),
        transcripts.overrideWith(
          Store.accum((_) => said ?? const IMapConst<String, Transcript>({})),
        ),
      },
    );

Future<void> _phone(WidgetTester tester, Scope forge) async {
  tester.view
    ..physicalSize = const Size(420, 900)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  addTearDown(forge.dispose);
  final app = Scope(
    overrides: {
      machines.overrideWith(
        Store.accum(
          (_) => IList<Machine>([Remote(name: "forge", scope: forge)]),
        ),
      ),
      phoneUpdate.overrideWith(Store.accum((_) => const PhoneUpdate.current())),
    },
  );
  addTearDown(app.dispose);
  await tester.pumpWidget(
    Caffeine(
      scopeFactory: (_) => app,
      child: MaterialApp.router(
        theme: Brightness.dark.desk,
        routerConfig: PhoneRouter().config(),
        builder: (context, child) =>
            PhoneMachines(child: Material(child: child)),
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
    expect(newlyNeeding("forge", before, after).map((alert) => alert.tab), [
      "1",
    ]);
    expect(newlyNeeding("forge", after, after), isEmpty);
  });

  test("the machine list reads back what was saved, and nothing that is "
      "not a list", () {
    final saved = machinesToJson(defaultMachines);
    expect(machinesFromJson(saved), defaultMachines);
    expect(machinesFromJson("[1, 2]"), isNull);
    expect(machinesFromJson("not json"), isNull);
  });

  test("the newest release is the APK with the largest build", () {
    const release = '''
{"assets": [
  {"name": "desk-100.apk", "browser_download_url": "https://x/desk-100.apk"},
  {"name": "notes.txt", "browser_download_url": "https://x/notes.txt"},
  {"name": "desk-205.apk", "browser_download_url": "https://x/desk-205.apk"}
]}''';
    expect(releaseOf(release), (build: 205, url: "https://x/desk-205.apk"));
    expect(releaseOf("{}"), isNull);
    expect(releaseOf("oops"), isNull);
  });

  test("a machine's alerts start from its first snapshot: what already "
      "waited stays quiet, what starts waiting alerts once", () async {
    final shown = <Alert>[];
    final forge = Scope(
      overrides: {
        remoteMachine.overrideWith(Store.accum((_) => "forge")),
        deskWorkspace.overrideWith(
          Store.accum((ctx) {
            ctx.on(_next, (next) async* {
              yield next;
            });
            return WorkspaceSnapshot();
          }),
        ),
        alertShown.overrideWith(Store.accum((_) => shown.add)),
      },
    );
    addTearDown(forge.dispose);
    forge.read(needingAlerts);
    await forge.fire(
      _next,
      _snapshot([_tab("1", attention: Attention.ATTENTION_NEEDS_YOU)]),
    );
    expect(shown, isEmpty);
    await forge.fire(
      _next,
      _snapshot([
        _tab("1", attention: Attention.ATTENTION_NEEDS_YOU),
        _tab("2", attention: Attention.ATTENTION_NEEDS_YOU),
      ]),
    );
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
    // Once among what needs the owner, once in its project.
    expect(find.text("#635 · build"), findsNWidgets(2));
    expect(find.text("mobile · forge · needs you"), findsOneWidget);
  });

  testWidgets("a tab opens full screen with its question and its composer, "
      "and back returns to the machines", (tester) async {
    final asked = Transcript.loaded(
      sequence: 1,
      state: ClaudeTabState(tabId: "635"),
      items: IList([
        Item(
          id: "q",
          question: QuestionRequest(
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
}
