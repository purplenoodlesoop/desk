import "package:caffeine/caffeine.dart";
import "package:desk/claude/store/actions.dart";
import "package:desk/claude/widget/asked.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";

QuestionRequest _request(List<Question> questions) =>
    QuestionRequest(requestId: "q", questions: questions);

Question _question(String text, {bool any = false}) => Question(
  question: text,
  multiSelect: any,
  options: [
    QuestionOption(label: "$text A"),
    QuestionOption(label: "$text B"),
  ],
);

Future<List<Map<String, String>>> _asked(
  WidgetTester tester,
  QuestionRequest request,
) async {
  final sent = <Map<String, String>>[];
  await tester.pumpWidget(
    Caffeine(
      scopeFactory: (_) => Scope(
        overrides: {
          claudeActions.overrideWith(
            Store.accum((ctx) {
              ctx
                  .on(answered)
                  .run(
                    (answer) => sent.add({
                      for (final entry
                          in (answer.answer as AnswerRequestAnswerAnswers)
                              .answers
                              .answers
                              .entries)
                        entry.key: entry.value,
                    }),
                  );
              return true;
            }),
          ),
        },
      ),
      child: MaterialApp(
        home: Material(
          child: Builder(
            builder: (context) {
              context.state(claudeActions, listen: false);
              return SingleChildScrollView(
                child: Asked(tab: "t", request: request),
              );
            },
          ),
        ),
      ),
    ),
  );
  return sent;
}

void main() {
  testWidgets("any question takes its own words, alone where one answer is "
      "asked and beside the picks where any number is", (tester) async {
    final sent = await _asked(
      tester,
      _request([_question("One"), _question("Any", any: true)]),
    );
    await tester.tap(find.text("One A"));
    await tester.pump();
    await tester.tap(find.text("Other…").first);
    await tester.pump();
    await tester.enterText(find.byType(TextField), "my own");
    await tester.tap(find.text("Any B"));
    await tester.tap(find.text("Other…").last);
    await tester.pump();
    await tester.enterText(find.byType(TextField).last, "and this");
    await tester.pump();
    await tester.tap(find.text("Send"));
    await tester.pump();
    expect(sent, [
      {"One": "my own", "Any": "Any B, and this"},
    ]);
  });

  testWidgets("a lone question answered in words goes out on Enter", (
    tester,
  ) async {
    final sent = await _asked(tester, _request([_question("Only")]));
    await tester.tap(find.text("Other…"));
    await tester.pump();
    await tester.enterText(find.byType(TextField), "neither");
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(sent, [
      {"Only": "neither"},
    ]);
  });
}
