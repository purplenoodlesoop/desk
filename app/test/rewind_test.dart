import "package:caffeine/caffeine.dart";
import "package:desk/app/glyph.dart";
import "package:desk/claude/store/actions.dart";
import "package:desk/claude/widget/user_message.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/workspace/store/tab_actions.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";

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
