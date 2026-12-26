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
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart" hide Tab;

extension on String {
  Project project(Folding folding) => Project(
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
  );
}

void main() {
  testWidgets("projects list their tabs by folding: auto lists them while "
      "one of the project's tabs is on screen", (tester) async {
    final snapshot = WorkspaceSnapshot(
      projects: [
        "shownAuto".project(Folding.FOLDING_AUTO),
        "hiddenAuto".project(Folding.FOLDING_AUTO),
        "hiddenOpen".project(Folding.FOLDING_OPEN),
        "shownClosed".project(Folding.FOLDING_CLOSED),
        "hiddenUnset".project(Folding.FOLDING_UNSPECIFIED),
      ],
      window: WindowLayout(
        focusedTab: "shownAuto-a",
        root: layout.Split(
          node: .branch(
            layout.Branch(
              id: "tabs",
              axis: layout.Axis.AXIS_ROW,
              ratio: 0.5,
              first: layout.Split(node: const .leaf("shownAuto-a")),
              second: layout.Split(node: const .leaf("shownClosed-a")),
            ),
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
  });
}
