import "package:caffeine/caffeine.dart";
import "package:desk/claude/model/transcript.dart";
import "package:desk/claude/store/actions.dart";
import "package:desk/claude/store/composers.dart";
import "package:desk/claude/store/refused.dart";
import "package:desk/claude/store/transcripts.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/gen/desk/v1/layout.pb.dart" as layout;
import "package:desk/gen/desk/v1/status.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/keyboard/store/focus_follow.dart";
import "package:desk/keyboard/widget/keys.dart";
import "package:desk/link/model/link.dart";
import "package:desk/link/store/link.dart";
import "package:desk/shell/model/feed.dart";
import "package:desk/shell/store/shells.dart";
import "package:desk/status/store/status.dart";
import "package:desk/workspace/store/sessions.dart";
import "package:desk/workspace/store/tab_actions.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:desk/workspace/widget/window_screen.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter/gestures.dart";
import "package:flutter/services.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart" hide Tab;

const _tabs = ["a", "b"];

final _snapshot = WorkspaceSnapshot(
  projects: [
    Project(
      id: "p",
      name: "desk",
      focusedTab: "a",
      tabs: [
        for (final id in _tabs)
          Tab(id: id, projectId: "p", name: id, kind: TabKind.TAB_KIND_CLAUDE),
      ],
    ),
  ],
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

Transcript _transcript(String tab) => Transcript.loaded(
  sequence: 1,
  state: ClaudeTabState(tabId: tab),
  items: IList([
    Item(id: "1", content: .assistantText("Words of $tab to copy")),
  ]),
);

class _Window extends StatelessWidget {
  const _Window();

  @override
  Widget build(BuildContext context) {
    context.state(focusFollower, listen: false);
    return const Keys(child: ShownTabs());
  }
}

extension on WidgetTester {
  /// Two tabs side by side, the left one focused and typed in. deskd says a
  /// pressed tab is focused only [lag] after the press.
  Future<List<String>> window(Duration lag) async {
    final copied = <String>[];
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == "Clipboard.setData") {
          copied.add((call.arguments as Map)["text"] as String);
        }
        return null;
      },
    );
    view
      ..physicalSize = const Size(1400, 800)
      ..devicePixelRatio = 1;
    addTearDown(view.reset);
    await pumpWidget(
      Caffeine(
        scopeFactory: (_) => Scope(
          overrides: {
            link.overrideWith(Store.accum((_) => const Link.up())),
            workspace.overrideWith(
              Store.accum((ctx) {
                ctx.on(tabFocused).parallel((tab) async* {
                  await Future<void>.delayed(lag);
                  yield (now) => now.deepCopy()..window.focusedTab = tab;
                });
                return _snapshot;
              }),
            ),
            status.overrideWith(Store.accum((_) => StatusSnapshot())),
            transcripts.overrideWith(
              Store.accum(
                (_) => IMap({for (final tab in _tabs) tab: _transcript(tab)}),
              ),
            ),
            models.overrideWith(
              Store.accum((_) => const IMapConst<String, IList<Model>>({})),
            ),
            sessions.overrideWith(
              Store.accum(
                (_) => const IMapConst<String, IList<SessionSummary>>({}),
              ),
            ),
            refusedTabs.overrideWith(
              Store.accum((_) => const ISetConst<String>({})),
            ),
            shells.overrideWith(
              Store.accum((_) => const IMapConst<String, Feed>({})),
            ),
          },
        ),
        child: const MaterialApp(home: Material(child: _Window())),
      ),
    );
    await pump(const Duration(milliseconds: 500));
    input("a").requestFocus();
    await pump();
    return copied;
  }

  FocusNode input(String tab) =>
      element(find.byType(ShownTabs))
          .state(composers, listen: false)[tab]!
          .focus;

  Offset start(String tab) =>
      getRect(find.textContaining("Words of $tab").first).centerLeft +
      const Offset(4, 0);

  Future<void> click(Offset at, Duration time) async {
    final mouse = await createGesture(kind: PointerDeviceKind.mouse);
    await mouse.down(at, timeStamp: time);
    await mouse.up(timeStamp: time);
    await pump(const Duration(milliseconds: 100));
  }

  Future<void> copy() async {
    await pump(const Duration(seconds: 1));
    await sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
    await sendKeyEvent(LogicalKeyboardKey.keyC);
    await sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
    await pump();
  }
}

void main() {
  final mac = TargetPlatformVariant.only(TargetPlatform.macOS);

  for (final lag in const [
    Duration(milliseconds: 5),
    Duration(milliseconds: 150),
    Duration(milliseconds: 400),
  ]) {
    testWidgets(
      "text dragged over in a tab that was not focused is selected and "
      "copied the first time, focused after $lag",
      variant: mac,
      (tester) async {
        final copied = await tester.window(lag);
        final mouse = await tester.startGesture(
          tester.start("b"),
          kind: PointerDeviceKind.mouse,
        );
        for (var step = 0; step < 10; step++) {
          await tester.pump(const Duration(milliseconds: 16));
          await mouse.moveBy(const Offset(12, 0));
        }
        await mouse.up();
        await tester.copy();
        expect(copied, [startsWith("Words of")]);
      },
    );

    testWidgets(
      "so is a double-clicked word, focused after $lag",
      variant: mac,
      (tester) async {
        final copied = await tester.window(lag);
        await tester.click(tester.start("b"), Duration.zero);
        await tester.click(
          tester.start("b"),
          const Duration(milliseconds: 120),
        );
        await tester.copy();
        expect(copied, ["Words"]);
      },
    );

    testWidgets(
      "a plain click there leaves its input box ready to type in, "
      "focused after $lag",
      variant: mac,
      (tester) async {
        await tester.window(lag);
        await tester.click(tester.start("b"), Duration.zero);
        await tester.pump(const Duration(seconds: 1));
        await tester.pump();
        expect(tester.input("b").hasFocus, isTrue);
      },
    );
  }
}
