import "package:caffeine/caffeine.dart";
import "package:desk/app/glyph.dart";
import "package:desk/claude/store/actions.dart";
import "package:desk/claude/widget/user_message.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart" hide Tab;

void main() {
  Future<List<(String, String)>> show(
    WidgetTester tester, {
    TabKind kind = TabKind.TAB_KIND_CLAUDE,
    String parent = "",
  }) async {
    final went = <(String, String)>[];
    await tester.pumpWidget(
      Caffeine(
        scopeFactory: (_) =>
            Scope(
              overrides: {
                workspace.overrideWith(
                  Store.accum(
                    (_) => WorkspaceSnapshot(
                      projects: [
                        Project(
                          id: "p",
                          tabs: [Tab(id: "t", projectId: "p", kind: kind)],
                        ),
                      ],
                    ),
                  ),
                ),
              },
            )..read(
              Store<bool>.accum((ctx) {
                ctx.on(rewound).run(went.add);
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
    expect(went, [("t", "m")]);
  });

  testWidgets("there is no way back where there can be none: an agent's tab, "
      "or a message Claude sent a subagent", (tester) async {
    await show(tester, kind: TabKind.TAB_KIND_AGENT);
    expect(back, findsNothing);
    await show(tester, parent: "a-subagent");
    expect(back, findsNothing);
  });
}
