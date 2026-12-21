import "package:caffeine/caffeine.dart";
import "package:desk/claude/store/jumps.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/palette/model/jump.dart";
import "package:desk/palette/store/palette.dart";
import "package:desk/workspace/store/actions.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart" hide Tab;

final _snapshot = WorkspaceSnapshot(
  projects: [
    Project(
      id: "p",
      name: "desk",
      tabs: [
        Tab(id: "a", projectId: "p", name: "focus"),
        Tab(id: "b", projectId: "p", name: "docs"),
      ],
    ),
  ],
);

SearchHit _hit(String tab, String item, {bool owner = false}) => SearchHit(
  tabId: tab,
  itemId: item,
  snippet: "the ratio type",
  owner: owner,
);

void main() {
  test("found messages show for the words they were found for, only in tabs "
      "still there, and say whose they are", () {
    final found = (
      "ratio",
      IList([_hit("a", "1", owner: true), _hit("gone", "2"), _hit("b", "3")]),
    );
    final hits = _snapshot.hitsFor("ratio ", found);
    expect(hits.map((jump) => jump.detail).toList(), ["You · focus", "docs"]);
    expect(_snapshot.hitsFor("rat", found), isEmpty);
  });

  testWidgets("choosing a found message shows its tab and asks it to show the "
      "message", (tester) async {
    final revealed = <String>[];
    late BuildContext context;
    await tester.pumpWidget(
      Caffeine(
        scopeFactory: (_) => Scope(
          overrides: {
            workspace.overrideWith(Store.accum((_) => _snapshot)),
            workspaceActions.overrideWith(
              Store.accum((ctx) {
                ctx.on(tabRevealed, (tab) async* {
                  revealed.add(tab);
                });
                return true;
              }),
            ),
          },
        ),
        child: Builder(
          builder: (built) {
            context = built
              ..state(paletteSelection, listen: false)
              ..state(jumps, listen: false)
              ..state(workspaceActions, listen: false);
            return const SizedBox();
          },
        ),
      ),
    );
    final hit = _snapshot.hitsFor("ratio", ("ratio", IList([_hit("b", "3")])));
    await context.fire(paletteChosen, hit.single);
    await tester.pump();
    expect(revealed, ["b"]);
    expect(context.state(jumps, listen: false).unlock, {"b": "3"});
    expect(hit.single, isA<HitJump>());
  });
}
