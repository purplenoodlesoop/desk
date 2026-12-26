import "package:caffeine/caffeine.dart";
import "package:desk/claude/widget/user_message.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/link/store/desk.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";

void main() {
  testWidgets("the owner's message draws on another machine, whose scope "
      "brings its own connection", (tester) async {
    final elsewhere = Scope(
      overrides: {
        desk.overrideWith(Store.accum((_) => Desk.remote("127.0.0.1", 9))),
      },
    );
    addTearDown(elsewhere.dispose);
    await tester.pumpWidget(
      Caffeine(
        scopeFactory: (_) => elsewhere.fork(),
        child: MaterialApp(
          home: Material(
            child: UserMessage(
              text: "hi there",
              item: Item(id: "1", content: const .userText("hi there")),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text("hi there"), findsOneWidget);
  });
}
