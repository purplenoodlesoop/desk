import "package:desk/app/tone.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/workspace/model/tab_labels.dart";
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
        for (final tab in project.listedTabs)
          TabRow(
            key: ValueKey(tab.id),
            project: project,
            tab: tab,
            focused: focused && tab.id == project.focusedTab,
          ),
        NewTabRow(project: project),
      ],
    ),
  );
}
