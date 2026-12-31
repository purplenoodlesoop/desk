import "dart:async";
import "dart:convert";
import "dart:io";
import "dart:ui" as ui;

import "package:caffeine/caffeine.dart";
import "package:desk/app/app.dart";
import "package:desk/app/theme.dart";
import "package:desk/app/tone.dart";
import "package:desk/attention/store/notifier.dart";
import "package:desk/attention/store/report.dart";
import "package:desk/claude/model/transcript.dart";
import "package:desk/claude/store/actions.dart";
import "package:desk/claude/store/endings.dart";
import "package:desk/claude/store/refused.dart";
import "package:desk/claude/store/transcripts.dart";
import "package:desk/claude/widget/asked.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/gen/desk/v1/status.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/keyboard/model/key_hints.dart";
import "package:desk/keyboard/store/overlays.dart";
import "package:desk/link/model/link.dart";
import "package:desk/link/store/calls.dart";
import "package:desk/link/store/desk.dart";
import "package:desk/link/store/link.dart";
import "package:desk/machine/model/machine.dart";
import "package:desk/machine/store/machines.dart";
import "package:desk/machine/store/remote.dart";
import "package:desk/palette/store/palette.dart";
import "package:desk/palette/widget/palette.dart";
import "package:desk/phone/phone_router.dart";
import "package:desk/phone/phone_router.gr.dart";
import "package:desk/phone/store/folds.dart";
import "package:desk/phone/widget/phone_app.dart";
import "package:desk/shell/model/feed.dart";
import "package:desk/shell/store/shells.dart";
import "package:desk/status/store/claude_news.dart";
import "package:desk/status/store/status.dart";
import "package:desk/workspace/store/sessions.dart";
import "package:desk/workspace/store/shown_sidebar.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:fixnum/fixnum.dart";
import "package:flterm/flterm.dart";
import "package:flutter/foundation.dart";
import "package:flutter/gestures.dart";
import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart" hide Tab;
import "package:protobuf/well_known_types/google/protobuf/timestamp.pb.dart";

import "falcon.dart";
import "scene.dart";

final class Shots {
  const Shots(this.tester);

  final WidgetTester tester;

  static final String out =
      Platform.environment["DESK_SHOTS"] ?? Directory.systemTemp.path;

  /// What waits for an idle moment is done at once. Flutter asks for that
  /// moment again and again while something moves, and in a test no time
  /// passes meanwhile: a terminal that packs its history would wait for ever.
  void idle() => tester.binding.schedulingStrategy = ({
    required priority,
    required scheduler,
  }) => true;

  Future<void> fonts() async {
    idle();
    for (final (family, files) in [
      (
        "Inter",
        ["Inter-Regular.ttf", "Inter-Medium.ttf", "Inter-SemiBold.ttf"],
      ),
      (
        "FiraCode Nerd Font Mono",
        ["FiraCodeNerdFontMono-Regular.ttf", "FiraCodeNerdFontMono-Medium.ttf"],
      ),
      ("Noto Sans Symbols 2", ["NotoSansSymbols2-Regular.otf"]),
    ]) {
      final loader = FontLoader(family);
      for (final file in files) {
        final bytes = File("assets/fonts/$file").readAsBytesSync();
        loader.addFont(Future.value(ByteData.sublistView(bytes)));
      }
      await loader.load();
    }
  }

  Future<void> take(
    String name,
    Set<StoreOverride> overrides, {
    Future<void> Function()? act,
    Size size = const Size(1632, 892),
    Widget app = const DeskApp(),
  }) async {
    tester.view
      ..physicalSize = size * 2
      ..devicePixelRatio = 2;
    final key = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: Caffeine(
          scopeFactory: (_) => Scope(overrides: overrides),
          child: app,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
    await act?.call();
    final boundary = key.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary) {
      return;
    }
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      if (png != null) {
        File("$out/$name.png").writeAsBytesSync(png.buffer.asUint8List());
      }
    });
    await tester.pumpWidget(const SizedBox.shrink());
  }
}

void main() {
  const scene = Scene();

  IMap<String, Feed> terminals() {
    final zsh =
        TerminalController(config: const TerminalConfig(cols: 60, rows: 12))
          ..write(
            utf8.encode(
              "\x1b[38;2;179;107;255mdesk\x1b[0m "
              "\x1b[38;2;138;138;138mmain\x1b[0m "
              "❯ git status -s\r\n M backend/src/Desk/Layout.hs\r\n"
              " M proto/buf.yaml\r\n\x1b[38;2;179;107;255mdesk\x1b[0m "
              "\x1b[38;2;138;138;138mmain\x1b[0m ❯ ",
            ),
          );
    return IMap({"desk/zsh": Feed.live(terminal: zsh, focus: FocusNode())});
  }

  Set<StoreOverride> base({
    IMap<String, Transcript>? shown,
    Link state = const Link.up(),
    bool sheet = false,
    bool zoomed = false,
    bool three = false,
    (String, IList<SearchHit>)? found,
    WorkspaceSnapshot? snapshot,
    IList<Machine>? others,
    StatusSnapshot? told,
    IMap<String, IList<Model>>? offered,
  }) => {
    machineAddresses.overrideWith(
      Store.accum((_) => const IMapConst<String, String>({})),
    ),
    if (others != null)
      machines.overrideWith(
        Store.accum((_) => others.insert(0, const Machine.local())),
      ),
    if (found != null) ...{
      paletteHits.overrideWith(Store.accum((_) => found)),
      // Derived from the overridden workspace, which it can't see here.
      paletteEntries.overrideWith(Store.accum((_) => const IListConst([]))),
    },
    link.overrideWith(Store.accum((_) => state)),
    workspace.overrideWith(
      Store.accum(
        (_) =>
            snapshot ??
            (zoomed
                ? (scene.workspace.deepCopy()..window.zoomedTab = "desk/focus")
                : three
                ? (scene.workspace.deepCopy()
                    ..window.root = scene.threeProjects)
                : scene.workspace),
      ),
    ),
    // A derived store can't read an overridden one (caffeine looks the
    // dependency up under the original store), so the sidebar's shown
    // state is given directly.
    shownSidebar.overrideWith(Store.accum((_) => scene.workspace.sidebar)),
    status.overrideWith(Store.accum((_) => told ?? scene.status)),
    transcripts.overrideWith(Store.accum((_) => shown ?? scene.transcripts)),
    models.overrideWith(Store.accum((_) => offered ?? scene.models)),
    sessions.overrideWith(
      Store.accum(
        (_) => IMap({
          "desk": IList([
            SessionSummary(
              sessionId: "s1",
              title: "proto contract",
              lastModified: Timestamp.fromDateTime(
                DateTime.now().subtract(const Duration(days: 1)),
              ),
            ),
            SessionSummary(
              sessionId: "s2",
              title: "nix darwin module",
              lastModified: Timestamp.fromDateTime(
                DateTime.now().subtract(const Duration(days: 3)),
              ),
            ),
          ]),
        }),
      ),
    ),
    refusedTabs.overrideWith(
      Store.accum(
        (_) => (shown ?? scene.transcripts).entries
            .where((entry) => entry.value.known?.failure.isNotEmpty ?? false)
            .map((entry) => entry.key)
            .toISet(),
      ),
    ),
    notifier.overrideWith(Store.accum((_) => 0)),
    // A tap here must not reach the deskd of whoever takes the shots.
    desk.overrideWith(Store.accum((_) => Desk.remote("127.0.0.1", 1))),
    fault.overrideWith(Store.accum((_) => null)),
    // Nothing here is told by the system.
    claudeNews.overrideWith(Store.accum((_) => const ISetConst({}))),
    viewReport.overrideWith(Store.accum((_) => ReportViewRequest())),
    shells.overrideWith(Store.accum((_) => terminals())),
    newTabFor.overrideWith(Store.accum((_) => sheet ? "desk" : null)),
  };

  testWidgets("window", (tester) async {
    final shots = Shots(tester);
    await shots.fonts();
    // Tests default to the light appearance; desk's shots are dark unless
    // named otherwise.
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await shots.take("window", base());
    await shots.take("zoomed", base(zoomed: true));
    await shots.take(
      "search",
      base(
        found: (
          "ratio",
          IList([
            SearchHit(
              tabId: "desk/focus",
              itemId: "3",
              snippet:
                  "…so a branch's ratio is a Ratio, and an invalid "
                  "split can't be built…",
            ),
            SearchHit(
              tabId: "atlas/matters",
              itemId: "1",
              snippet: "Why does the ratio test pin the old type?",
              owner: true,
            ),
          ]),
        ),
      ),
      act: () async {
        await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.enterText(
          find.descendant(
            of: find.byType(Palette),
            matching: find.byType(TextField),
          ),
          "ratio",
        );
        await tester.pump(const Duration(milliseconds: 50));
      },
    );
    await shots.take("three-projects", base(three: true));
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await shots.take("window-light", base());
    await shots.take("claude-changed-light", base(told: scene.changedClaude));
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await shots.take("claude-changed", base(told: scene.changedClaude));
    await shots.take("new-tab", base(sheet: true));
    await shots.take(
      "disconnected",
      base(
        state: Link.down(
          reason: "deskd is not running.",
          detail: "gRPC UNAVAILABLE: connection refused",
          retryAt: DateTime(2026, 12, 14, 14, 32),
          since: DateTime(2026, 12, 14, 14, 30),
        ),
      ),
    );
    final machineShot = IList<Machine>([
      Remote(
        name: "forge",
        scope: Scope(overrides: base(snapshot: scene.forge)),
      ),
      Remote(
        name: "work Mac",
        scope: Scope(
          overrides: base(
            snapshot: scene.workMac,
            state: Link.down(
              reason: "deskd on work Mac cannot be reached.",
              detail: "gRPC UNAVAILABLE: connection timed out",
              retryAt: DateTime(2026, 12, 21, 9, 41),
              since: DateTime.now().subtract(const Duration(minutes: 12)),
            ),
          ),
        ),
      ),
    ]);
    await shots.take(
      "machines",
      base(others: machineShot),
      act: () async {
        final list = tester.state<ScrollableState>(
          find
              .ancestor(
                of: find.text("forge"),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        list.position.jumpTo(list.position.maxScrollExtent);
        await tester.pump(const Duration(milliseconds: 50));
      },
    );
    await shots.take(
      "machines-forge",
      base(others: machineShot),
      act: () async {
        await tester.ensureVisible(find.text("#41 · verify"));
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tap(find.text("#41 · verify"));
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pump(const Duration(milliseconds: 400));
      },
    );
    final refused = scene.transcripts.add(
      "atlas/matters",
      Transcript.loaded(
        sequence: 1,
        items: const IListConst([]),
        state: ClaudeTabState(
          tabId: "atlas/matters",
          failure: "Claude Code would use an API key from apiKeyHelper",
        ),
      ),
    );
    await shots.take("refused", base(shown: refused));
    final asking = scene.transcripts.add(
      "atlas/matters",
      Transcript.loaded(
        sequence: 1,
        state: ClaudeTabState(
          tabId: "atlas/matters",
          turn: TurnState.TURN_STATE_WAITING_FOR_YOU,
        ),
        items: IList([
          Item(
            id: "1",
            content: const .assistantText("Two tests pin the old ratio type."),
          ),
          Item(
            id: "2",
            content: .question(
              QuestionRequest(
                requestId: "q",
                questions: [
                  Question(
                    question:
                        "Rewrite the old tests for the new type, "
                        "or delete them?",
                    options: [
                      QuestionOption(
                        label: "Rewrite them",
                        description: "Keep the coverage, update the type",
                      ),
                      QuestionOption(
                        label: "Delete them",
                        description: "The new property covers both",
                      ),
                    ],
                  ),
                  Question(
                    question: "What else goes into this change?",
                    multiSelect: true,
                    options: [
                      QuestionOption(
                        label: "The migration",
                        description: "Old layouts open as one split",
                      ),
                      QuestionOption(
                        label: "The changelog",
                        description: "One line under Unreleased",
                      ),
                      QuestionOption(label: "The docs"),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ]),
      ),
    );
    await shots.take("question", base(shown: asking));
    await shots.take(
      "shortcuts",
      base(),
      act: () async {
        await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.slash);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
        await tester.pump(const Duration(milliseconds: 50));
      },
    );
    await shots.take(
      "question-picked",
      base(shown: asking),
      act: () async {
        for (final label in ["Rewrite them", "The migration", "The docs"]) {
          await tester.tap(find.text(label));
        }
        await tester.tap(find.text("Other…").last);
        await tester.pump();
        await tester.enterText(
          find
              .descendant(
                of: find.byType(Asked),
                matching: find.byType(TextField),
              )
              .last,
          "the release notes",
        );
        await tester.pump(const Duration(milliseconds: 50));
      },
    );
    final steady = scene.transcripts;
    final live = steady
        .update(
          "desk/focus",
          (transcript) => switch (transcript) {
            final Loaded loaded => loaded.copyWith(
              state: loaded.state.deepCopy()
                ..tasks.clear()
                ..runs.addAll(scene.runs)
                ..liveness = scene.live(Phase.PHASE_TOOL, agents: 2),
              items: loaded.items.addAll([
                Item(
                  id: "6",
                  content: .toolCall(
                    ToolCall(
                      toolUseId: "ta",
                      name: "Agent",
                      summary: "Find every path that cancels a wake-up",
                    ),
                  ),
                ),
                Item(
                  id: "7",
                  content: .toolCall(
                    ToolCall(
                      toolUseId: "tp",
                      name: "Agent",
                      summary: "Plan the focus tree",
                      done: true,
                      agent: AgentUsage(
                        toolUses: 23,
                        tokens: Int64(45200),
                        durationMs: Int64(70000),
                      ),
                    ),
                  ),
                ),
              ]),
            ),
            _ => transcript,
          },
        )
        .update(
          "atlas/matters",
          (transcript) => switch (transcript) {
            final Loaded loaded => loaded.copyWith(
              state: loaded.state.deepCopy()
                ..runs.addAll(scene.runs.skip(1).take(2)),
            ),
            _ => transcript,
          },
        );
    await shots.take("liveness", base(shown: live));
    await shots.take(
      "liveness-open",
      base(shown: live)..add(
        expanded.overrideWith(
          Store.accum((_) => ISet(const ["desk/focus/runs"])),
        ),
      ),
    );
    await shots.take(
      "liveness-retry",
      base(
        shown: live.update(
          "desk/focus",
          (transcript) => switch (transcript) {
            final Loaded loaded => loaded.copyWith(
              state: loaded.state.deepCopy()
                ..liveness = scene.live(Phase.PHASE_RETRYING),
            ),
            _ => transcript,
          },
        ),
      ),
    );
    Future<void> Function() hover(String text, {bool press = false}) =>
        () async {
          final at = tester.getCenter(find.text(text).first);
          final gesture = await tester.createGesture(
            kind: PointerDeviceKind.mouse,
          );
          await gesture.addPointer(location: Offset.zero);
          await gesture.moveTo(at);
          if (press) {
            await gesture.down(at);
          }
          await tester.pump(const Duration(milliseconds: 20));
          await tester.pump(const Duration(milliseconds: 130));
          if (press) {
            await gesture.cancel();
          } else {
            await gesture.removePointer();
          }
        };
    await shots.take("hover-row", base(), act: hover("loop"));
    await shots.take("hover-pill", base(), act: hover("app"));
    await shots.take("hover-chip", base(), act: hover("Opus 5.5"));
    await shots.take(
      "press-add",
      base(),
      act: hover("Add project", press: true),
    );
    await shots.take(
      "drag-project",
      base(),
      act: () async {
        final from = tester.getCenter(find.text("loop").first);
        const to = Offset(1580, 420);
        final gesture = await tester.startGesture(
          from,
          kind: PointerDeviceKind.mouse,
        );
        for (var step = 1; step <= 5; step++) {
          await gesture.moveTo(Offset.lerp(from, to, step / 5) ?? to);
          await tester.pump(const Duration(milliseconds: 16));
        }
        await tester.pump(const Duration(milliseconds: 50));
        await gesture.cancel();
      },
    );
    expect(UsageWindow().utilization, 0);
  });

  testWidgets("fork and switch", (tester) async {
    const falcon = Falcon();
    final shots = Shots(tester);
    await shots.fonts();
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    for (final (look, light) in [
      (Brightness.dark, ""),
      (Brightness.light, "-light"),
    ]) {
      tester.platformDispatcher.platformBrightnessTestValue = look;
      Tone.brightness = look;
      Set<StoreOverride> of(
        WorkspaceSnapshot snapshot,
        IMap<String, Transcript> said, {
        String ending = "",
      }) => {
        ...base(
          snapshot: snapshot,
          shown: said,
          offered: falcon.models(snapshot),
        ),
        deskWorkspace.overrideWith(Store.accum((_) => snapshot)),
        if (ending.isNotEmpty)
          endings.overrideWith(
            Store.accum(
              (_) => IMap({
                "falcon/queue": ("codex", [ending].lock),
              }),
            ),
          ),
      };
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      await shots.take("switched$light", of(falcon.workspace, falcon.said));
      await shots.take(
        "went-back$light",
        of(falcon.workspace, falcon.wentBack),
      );
      await shots.take(
        "popup$light",
        of(falcon.workspace, falcon.said),
        act: () => shots.opened("GPT-6.3 Astra"),
      );
      await shots.take(
        "popup-running$light",
        of(falcon.before, falcon.running(next: "codex")),
        act: () => shots.opened("Opus 5.6"),
      );
      await shots.take(
        "popup-ending$light",
        of(falcon.before, falcon.running(), ending: "npm run dev"),
        act: () => shots.opened("Opus 5.6"),
      );
      await shots.take(
        "tab-menu$light",
        of(falcon.workspace, falcon.said),
        act: () async {
          await tester.tap(
            find.text("Release notes"),
            buttons: kSecondaryButton,
          );
          await tester.pump(const Duration(milliseconds: 50));
          await tester.pump(const Duration(milliseconds: 300));
        },
      );
      debugDefaultTargetPlatformOverride = null;
      final phone = falcon.workspace..clearWindow();
      for (final (name, tab, act) in [
        ("phone-switched", "falcon/queue", null),
        ("phone-popup-running", "falcon/queue", () => shots.opened("Opus 5.6")),
        ("phone-popup", "falcon/queue", () => shots.opened("GPT-6.3 Astra")),
        ("phone-fork", "falcon/fork", null),
        ("phone-went-back", "falcon/queue", null),
        ("phone-home", "", null),
      ]) {
        KeyHints.hide();
        final running = name == "phone-popup-running";
        final said = switch (name) {
          "phone-popup-running" => falcon.running(next: "codex"),
          "phone-went-back" => falcon.wentBack,
          _ => falcon.said,
        };
        final forge = Scope(
          overrides: {
            ...of(running ? (falcon.before..clearWindow()) : phone, said),
            remoteMachine.overrideWith(Store.accum((_) => "forge")),
          },
        );
        final router = PhoneRouter();
        await shots.take(
          "$name$light",
          {
            machines.overrideWith(
              Store.accum((_) => [Remote(name: "forge", scope: forge)].lock),
            ),
            foldShelf.overrideWith(Store.accum((_) => const _NoShelf())),
          },
          size: const Size(400, 860),
          app: Builder(
            builder: (context) => MaterialApp.router(
              debugShowCheckedModeBanner: false,
              theme: look.desk,
              routerConfig: router.config(),
              builder: (context, child) => PhoneMachines(
                child: PhoneFrame(child: child ?? const SizedBox.shrink()),
              ),
            ),
          ),
          act: () async {
            if (tab.isNotEmpty) {
              unawaited(router.push(PhoneTabRoute(machine: "forge", tab: tab)));
              await tester.pump(const Duration(milliseconds: 50));
              await tester.pump(const Duration(milliseconds: 600));
              await tester.pump(const Duration(milliseconds: 50));
            }
            await act?.call();
          },
        );
        KeyHints.show();
        forge.dispose();
      }
    }
  });

  testWidgets("phone", (tester) async {
    final shots = Shots(tester);
    await shots.fonts();
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    for (final (name, look) in [
      ("phone-claude-changed", Brightness.dark),
      ("phone-claude-changed-light", Brightness.light),
    ]) {
      tester.platformDispatcher.platformBrightnessTestValue = look;
      final forge = Scope(
        overrides: {
          ...base(snapshot: scene.forge, told: scene.changedClaude),
          deskWorkspace.overrideWith(Store.accum((_) => scene.forge)),
          remoteMachine.overrideWith(Store.accum((_) => "forge")),
        },
      );
      await shots.take(
        name,
        {
          machines.overrideWith(
            Store.accum((_) => [Remote(name: "forge", scope: forge)].lock),
          ),
          foldShelf.overrideWith(Store.accum((_) => const _NoShelf())),
        },
        size: const Size(420, 900),
        app: Builder(
          builder: (context) {
            Tone.brightness = look;
            return MaterialApp.router(
              debugShowCheckedModeBanner: false,
              theme: look.desk,
              routerConfig: PhoneRouter().config(),
              builder: (context, child) => PhoneMachines(
                child: PhoneFrame(child: child ?? const SizedBox.shrink()),
              ),
            );
          },
        ),
      );
      forge.dispose();
    }
  });
}

/// A conversation that Codex goes on with, and a fork of it, as the machine and
/// the phone show them.
extension on Shots {
  Future<void> opened(String chip) async {
    await tester.tap(find.text(chip).first);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 300));
  }
}

final class _NoShelf implements FoldShelf {
  const _NoShelf();

  @override
  Future<ISet<String>?> read() async => null;

  @override
  Future<void> write(ISet<String> folded) async {}
}
