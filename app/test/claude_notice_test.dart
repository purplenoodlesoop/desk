import "package:caffeine/caffeine.dart";
import "package:desk/claude/widget/claude_notice.dart";
import "package:desk/claude/widget/transcript_scroller.dart";
import "package:desk/claude/widget/user_message.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";

void main() {
  const summary = 'Background command "Wait for CI" completed (exit code 0)';

  final items = [
    Item(id: "u1", content: const .userText("Tidy the sidebar")),
    for (var step = 0; step < 10; step++)
      Item(
        id: "a$step",
        content: .assistantText("Step $step. ${"Some words. " * 30}"),
      ),
    Item(
      id: "task:run-1",
      content: .claudeNotice(
        ClaudeNotice(
          summary: summary,
          text:
              "<task-notification>\n<summary>$summary</summary>\n"
              "</task-notification>",
        ),
      ),
    ),
    Item(id: "a10", content: const .assistantText("Done.")),
  ].lock;

  testWidgets(
    "Claude Code's notice is a folded row, never the owner's message, and the "
    "pinned prompt stays the owner's",
    (tester) async {
      tester.view
        ..physicalSize = const Size(700, 500)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        Caffeine(
          scopeFactory: (_) => Scope(),
          child: MaterialApp(
            home: Material(
              child: TranscriptScroller(
                tab: "t",
                items: items,
                streaming: false,
                query: null,
              ),
            ),
          ),
        ),
      );
      for (var frame = 0; frame < 4; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
      }

      final notice = find.byType(ClaudeNoticeView, skipOffstage: false);
      expect(notice, findsOneWidget);
      expect(
        find.descendant(
          of: notice,
          matching: find.byType(UserMessage, skipOffstage: false),
        ),
        findsNothing,
      );
      final owners = tester
          .widgetList<UserMessage>(
            find.byType(UserMessage, skipOffstage: false),
          )
          .map((message) => message.item.id)
          .toSet();
      expect(owners, {"u1"});

      final pinned = tester
          .widgetList<UserMessage>(
            find
                .byWidgetPredicate(
                  (widget) => widget is UserMessage && widget.compact,
                )
                // The bubble hugs its text, at the right.
                .hitTestable(at: const Alignment(0.95, 0)),
          )
          .map(
            (message) => (message.item.content as ItemContentUserText).userText,
          )
          .toList();
      expect(pinned, ["Tidy the sidebar"]);
    },
  );
}
