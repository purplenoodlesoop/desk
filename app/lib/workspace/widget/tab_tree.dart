import "package:caffeine/caffeine.dart";
import "package:desk/app/tone.dart";
import "package:desk/app/watch.dart";
import "package:desk/claude/model/at_work.dart";
import "package:desk/claude/model/transcript.dart";
import "package:desk/claude/store/transcripts.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/workspace/model/tab_labels.dart";
import "package:desk/workspace/widget/new_tab_row.dart";
import "package:desk/workspace/widget/tab_row.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:material_ui/material_ui.dart";

/// The project's tabs, but for those that wait for the owner: they stand at
/// the top of the sidebar until they have been seen to.
class TabTree extends Watch<IMap<String, Transcript>, ISet<String>> {
  const TabTree({required this.project, required this.focused, super.key});

  final Project project;
  final bool focused;

  @override
  Store<IMap<String, Transcript>> get store => transcripts;

  @override
  ISet<String> pick(IMap<String, Transcript> value) =>
      value.awaiting([project]);

  @override
  Widget show(BuildContext context, ISet<String> value) => Container(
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
          if (!value.contains(tab.id))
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
