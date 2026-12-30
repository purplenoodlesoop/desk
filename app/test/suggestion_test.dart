import "package:caffeine/caffeine.dart";
import "package:desk/claude/model/composer.dart";
import "package:desk/claude/model/transcript.dart";
import "package:desk/claude/store/composers.dart";
import "package:desk/claude/store/transcripts.dart";
import "package:desk/claude/widget/composer_box.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter/services.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart" hide Tab;

void main() {
  testWidgets("Claude Code's guess at the next prompt shows in the empty "
      "field and Tab takes it", (tester) async {
    final composer = Composer(
      field: TextEditingController(),
      focus: FocusNode(),
    );
    await tester.pumpWidget(
      Caffeine(
        scopeFactory: (_) => Scope(
          overrides: {
            composers.overrideWith(Store.accum((_) => IMap({"a": composer}))),
            transcripts.overrideWith(
              Store.accum(
                (_) => IMap({
                  "a": Transcript.loaded(
                    sequence: 1,
                    items: const IListConst([]),
                    state: ClaudeTabState(
                      tabId: "a",
                      suggestion: "run the tests",
                    ),
                  ),
                }),
              ),
            ),
          },
        ),
        child: MaterialApp(
          home: Material(
            child: ComposerBox(entry: Tab(id: "a")),
          ),
        ),
      ),
    );
    expect(find.textContaining("run the tests"), findsOneWidget);
    composer.focus.requestFocus();
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    expect(composer.field.text, isEmpty, reason: "that moves to the next tab");
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(composer.field.text, "run the tests");
  });
}
