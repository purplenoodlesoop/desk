import "package:caffeine/caffeine.dart";
import "package:desk/claude/model/transcript.dart";
import "package:desk/claude/store/refused.dart";
import "package:desk/claude/store/transcripts.dart";
import "package:desk/gen/desk/v1/layout.pb.dart" as layout;
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/link/model/link.dart";
import "package:desk/link/store/link.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:desk/workspace/widget/project_list.dart";
import "package:desk/workspace/widget/tab_tree.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart" hide Tab;

extension on String {
  Project project(Folding folding, {layout.Split? split}) => Project(
    id: this,
    name: this,
    folder: "/tmp/$this",
    folding: folding,
    focusedTab: "$this-a",
    tabs: [
      for (final tab in ["a", "b", "c"])
        Tab(
          id: "$this-$tab",
          projectId: this,
          name: "$this-$tab",
          kind: TabKind.TAB_KIND_CLAUDE,
        ),
    ],
    splits: [?split],
  );
}

void main() {
  testWidgets("projects list their tabs by folding, and a split is one group", (
    tester,
  ) async {
    final pair = layout.Split(
      branch: layout.Branch(
        id: "pair",
        axis: layout.Axis.AXIS_ROW,
        ratio: 0.5,
        first: layout.Split(leaf: "shownAuto-a"),
        second: layout.Split(leaf: "shownAuto-b"),
      ),
    );
    final snapshot = WorkspaceSnapshot(
      projects: [
        "shownAuto".project(Folding.FOLDING_AUTO, split: pair),
        "hiddenAuto".project(Folding.FOLDING_AUTO),
        "hiddenOpen".project(Folding.FOLDING_OPEN),
        "shownClosed".project(Folding.FOLDING_CLOSED),
        "hiddenUnset".project(Folding.FOLDING_UNSPECIFIED),
      ],
      window: WindowLayout(
        focusedProject: "shownAuto",
        root: layout.Split(
          branch: layout.Branch(
            id: "cards",
            axis: layout.Axis.AXIS_ROW,
            ratio: 0.5,
            first: layout.Split(leaf: "shownAuto"),
            second: layout.Split(leaf: "shownClosed"),
          ),
        ),
      ),
    );
    await tester.pumpWidget(
      Caffeine(
        scopeFactory: (_) => Scope(
          overrides: {
            link.overrideWith(Store.accum((_) => const Link.up())),
            workspace.overrideWith(Store.accum((_) => snapshot)),
            refusedTabs.overrideWith(
              Store.accum((_) => const ISetConst<String>({})),
            ),
            transcripts.overrideWith(
              Store.accum((_) => const IMapConst<String, Transcript>({})),
            ),
          },
        ),
        child: const MaterialApp(
          home: Material(child: SizedBox(width: 240, child: ProjectList())),
        ),
      ),
    );
    await tester.pumpAndSettle();

    for (final (project, listed) in [
      ("shownAuto", true),
      ("hiddenAuto", false),
      ("hiddenOpen", true),
      ("shownClosed", false),
      ("hiddenUnset", false),
    ]) {
      expect(
        find.text("$project-c"),
        listed ? findsOneWidget : findsNothing,
        reason: project,
      );
    }

    final group = find.byType(TabGroup);
    expect(group, findsOneWidget);
    for (final (tab, inside) in [
      ("shownAuto-a", true),
      ("shownAuto-b", true),
      ("shownAuto-c", false),
    ]) {
      expect(
        find.descendant(of: group, matching: find.text(tab)),
        inside ? findsOneWidget : findsNothing,
        reason: tab,
      );
    }
  });
}
