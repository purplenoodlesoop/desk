import "dart:async";

import "package:desk/app/press.dart";
import "package:desk/app/ring.dart";
import "package:desk/app/scroll/smooth_scroll.dart";
import "package:desk/app/tone.dart";
import "package:desk/gen/desk/v1/layout.pb.dart" as layout;
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/keyboard/store/overlays.dart";
import "package:desk/workspace/model/run.dart";
import "package:desk/workspace/model/shown.dart";
import "package:desk/workspace/model/tree.dart";
import "package:desk/workspace/store/tab_actions.dart";
import "package:desk/workspace/widget/pill.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

class Strip extends StatelessWidget {
  const Strip({required this.project, required this.cardFocused, super.key});

  final Project project;
  final bool cardFocused;

  @override
  Widget build(BuildContext context) => SmoothScroll(
    builder: (context, controller) => SingleChildScrollView(
      controller: controller,
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Row(
        spacing: 6,
        children: [
          for (final run in project.runs)
            switch (run) {
              Single(:final tab) => Pill(
                key: ValueKey(tab.id),
                project: project,
                tab: tab,
                grouped: false,
                cardFocused: cardFocused,
              ),
              Group(:final group) => _Group(
                key: ValueKey(group.leaves.join()),
                project: project,
                group: group,
                cardFocused: cardFocused,
              ),
            },
          _NewTab(project: project),
        ],
      ),
    ),
  );
}

class _Group extends StatelessWidget {
  const _Group({
    required this.project,
    required this.group,
    required this.cardFocused,
    super.key,
  });

  final Project project;
  final layout.Split group;
  final bool cardFocused;

  @override
  Widget build(BuildContext context) {
    final members = project.tabs.where((tab) => group.holds(tab.id));
    return Container(
      padding: const EdgeInsets.all(3),
      foregroundDecoration: Tone.accent.color.inset(10),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 3,
        children: [
          for (final tab in members)
            Pill(
              key: ValueKey(tab.id),
              project: project,
              tab: tab,
              grouped: true,
              cardFocused: cardFocused,
            ),
        ],
      ),
    );
  }
}

class _NewTab extends StatelessWidget {
  const _NewTab({required this.project});

  final Project project;

  @override
  Widget build(BuildContext context) => DragTarget<String>(
    onWillAcceptWithDetails: (details) => project.tab(details.data) != null,
    onAcceptWithDetails: (details) {
      if (project.groupOf(details.data) != null) {
        unawaited(context.fire(tabUnsplit, details.data));
      }
      final order = project.tabs
          .map((tab) => tab.id)
          .where((id) => id != details.data)
          .toIList()
          .add(details.data);
      unawaited(context.fire(tabsReordered, (project.id, order)));
    },
    builder: (context, _, _) => Press(
      onTap: () => unawaited(context.fire(newTabToggled, project.id)),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(8)),
      child: SizedBox(
        width: 32,
        height: 32,
        child: Center(
          child: Text(
            "+",
            style: TextStyle(fontSize: 16, color: Tone.muted.color),
          ),
        ),
      ),
    ),
  );
}
