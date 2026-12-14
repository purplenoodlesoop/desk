import "package:desk/app/ring.dart";
import "package:desk/app/tone.dart";
import "package:desk/gen/desk/v1/layout.pb.dart" as layout;
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/workspace/model/run.dart";
import "package:desk/workspace/model/tree.dart";
import "package:desk/workspace/widget/new_tab_row.dart";
import "package:desk/workspace/widget/tab_row.dart";
import "package:material_ui/material_ui.dart";

class TabTree extends StatelessWidget {
  const TabTree({required this.project, required this.focused, super.key});

  final Project project;
  final bool focused;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(left: 18, top: 4, bottom: 8),
    padding: const EdgeInsets.only(left: 8),
    decoration: BoxDecoration(
      border: Border(left: BorderSide(color: Tone.box.color)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 2,
      children: [
        for (final run in project.runs)
          switch (run) {
            Single(:final tab) => TabRow(
              key: ValueKey(tab.id),
              project: project,
              tab: tab,
              focused: focused && tab.id == project.focusedTab,
            ),
            Group(:final group) => TabGroup(
              key: ValueKey(group.leaves.join()),
              project: project,
              group: group,
              focused: focused,
            ),
          },
        NewTabRow(project: project),
      ],
    ),
  );
}

class TabGroup extends StatelessWidget {
  const TabGroup({
    required this.project,
    required this.group,
    required this.focused,
    super.key,
  });

  final Project project;
  final layout.Split group;
  final bool focused;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(3),
    foregroundDecoration: Tone.accent.color.inset(9),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 2,
      children: [
        for (final tab in project.tabs.where((tab) => group.holds(tab.id)))
          TabRow(
            key: ValueKey(tab.id),
            project: project,
            tab: tab,
            focused: focused && tab.id == project.focusedTab,
          ),
      ],
    ),
  );
}
