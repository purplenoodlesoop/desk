import "package:caffeine/caffeine.dart";
import "package:desk/app/glyph.dart";
import "package:desk/claude/model/transcript.dart";
import "package:desk/claude/store/actions.dart";
import "package:desk/claude/store/transcripts.dart";
import "package:desk/claude/widget/bring_back_line.dart";
import "package:desk/claude/widget/queue_rows.dart";
import "package:desk/claude/widget/transcript_list.dart";
import "package:desk/claude/widget/user_message.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/image/store/image_reader.dart";
import "package:desk/image/widget/thumbnail.dart";
import "package:desk/workspace/store/tab_actions.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter/services.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart" hide Image;

void main() {
  Future<List<Object>> show(WidgetTester tester, {String parent = ""}) async {
    final went = <Object>[];
    await tester.pumpWidget(
      Caffeine(
        scopeFactory: (_) => Scope()
          ..read(
            Store<bool>.accum((ctx) {
              ctx
                ..on(rewound).run((where) => went.add(("back", where)))
                ..on(tabForked).run((where) => went.add(("fork", where)));
              return true;
            }),
          ),
        child: MaterialApp(
          home: Material(
            child: UserMessage(
              tab: "t",
              text: "hello",
              item: Item(
                id: "m",
                content: const .userText("hello"),
                parentToolUseId: parent,
              ),
            ),
          ),
        ),
      ),
    );
    return went;
  }

  final back = find.text(Glyph.rewind.char);
  final fork = find.text(Glyph.fork.char);

  testWidgets("going back asks once, and only a yes goes", (tester) async {
    final went = await show(tester);
    await tester.tap(back);
    await tester.pump();
    expect(went, isEmpty);
    await tester.tap(find.text("Keep"));
    await tester.pump();
    expect(find.text("Go back"), findsNothing);
    await tester.tap(back);
    await tester.pump();
    await tester.tap(find.text("Go back"));
    await tester.pump();
    expect(went, [("back", ("t", "m"))]);
  });

  testWidgets("what was gone back behind is brought back by the keyboard too, "
      "and only while deskd has it", (tester) async {
    final went = <(String, String)>[];
    final told = Event<ClaudeTabState>(debugLabel: "told");
    IMap<String, Transcript> transcript(ClaudeTabState state) => IMap({
      "t": Transcript.loaded(
        sequence: 1,
        state: state,
        items: [Item(id: "m", content: const .userText("hello"))].lock,
      ),
    });
    await tester.pumpWidget(
      Caffeine(
        scopeFactory: (_) =>
            Scope(
              overrides: {
                transcripts.overrideWith(
                  Store.accum((ctx) {
                    ctx.on(told).set(transcript);
                    return transcript(ClaudeTabState(canBringBack: true));
                  }),
                ),
              },
            )..read(
              Store<bool>.accum((ctx) {
                ctx.on(rewound).run(went.add);
                return true;
              }),
            ),
        child: const MaterialApp(
          home: Material(child: TranscriptList(tab: "t", query: null)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final line = find.byType(BringBackLine);
    expect(line, findsOneWidget);
    for (var i = 0; i < 5 && went.isEmpty; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
    }
    expect(went, [("t", "")]);
    tester.element(find.byType(TranscriptList)).fire(told, ClaudeTabState());
    await tester.pumpAndSettle();
    expect(line, findsNothing);
  });

  testWidgets("a queued message is taken out of the queue, also one that is "
      "pictures alone", (tester) async {
    final dropped = <DropQueuedRequest>[];
    await tester.pumpWidget(
      Caffeine(
        scopeFactory: (_) =>
            Scope(
              overrides: {
                imageReader.overrideWith(
                  Store.accum(
                    (_) =>
                        (_) async => Uint8List(0),
                  ),
                ),
              },
            )..read(
              Store<bool>.accum((ctx) {
                ctx.on(queuedDropped).run(dropped.add);
                return true;
              }),
            ),
        child: MaterialApp(
          home: Material(
            child: QueueRows(
              tab: "t",
              queue: [
                QueuedMessage(
                  id: "q",
                  images: [Image(key: "k")],
                ),
              ],
              steers: false,
            ),
          ),
        ),
      ),
    );
    expect(find.byType(Thumbnail), findsOneWidget);
    await tester.tap(find.text(Glyph.close.char));
    await tester.pump(const Duration(milliseconds: 300));
    expect(dropped, [DropQueuedRequest(tabId: "t", queuedId: "q")]);
  });

  testWidgets("a fork drops nothing, so it goes without being asked about", (
    tester,
  ) async {
    final went = await show(tester);
    await tester.tap(fork);
    await tester.pump();
    expect(went, [("fork", ("t", "m"))]);
  });

  testWidgets("a message to a subagent is not one to go back to or to fork "
      "from", (tester) async {
    await show(tester, parent: "a-subagent");
    expect(back, findsNothing);
    expect(fork, findsNothing);
  });
}
