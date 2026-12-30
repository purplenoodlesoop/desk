import "dart:async";

import "package:auto_route/auto_route.dart";
import "package:caffeine/caffeine.dart";
import "package:desk/app/glyph.dart";
import "package:desk/app/press.dart";
import "package:desk/app/tone.dart";
import "package:desk/app/watch.dart";
import "package:desk/app/when.dart";
import "package:desk/claude/model/at_work.dart";
import "package:desk/claude/model/transcript.dart";
import "package:desk/claude/store/transcripts.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/link/model/failure.dart";
import "package:desk/link/model/link.dart";
import "package:desk/link/store/link.dart";
import "package:desk/phone/phone_router.gr.dart";
import "package:desk/phone/widget/phone_sheets.dart";
import "package:desk/status/widget/usage_card.dart";
import "package:desk/workspace/model/nesting.dart";
import "package:desk/workspace/model/tab_labels.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:desk/workspace/widget/counts.dart";
import "package:desk/workspace/widget/disclosure.dart";
import "package:desk/workspace/widget/tab_face.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart" hide Tab;

/// One machine on the phone, as a card: its name and whether it answers,
/// then its projects as folders that open and close, each tab inside an
/// outlined card of its own. A tab opens full screen.
class MachineSection extends StatelessWidget {
  const MachineSection({
    required this.name,
    this.folded = const ISetConst<String>({}),
    this.onFold,
    super.key,
  });

  final String name;

  /// The closed folders, as `machine/project` keys.
  final ISet<String> folded;

  /// Opens or closes the folder of a project, by its key.
  final ValueChanged<String>? onFold;

  @override
  Widget build(BuildContext context) {
    final state = context.state(link);
    final projects = context.state(workspace).projects;
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      decoration: BoxDecoration(
        color: Tone.card.color,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Tone.edge.color),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              spacing: 8,
              children: [
                Text(
                  name,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Tone.bright.color,
                  ),
                ),
                Expanded(
                  child: Text(
                    switch (state) {
                      Up() => "",
                      Connecting() => "connecting…",
                      Down(reason: Failure.stranger) => Failure.stranger,
                      Down(:final since) =>
                        "offline since ${since.weekdayTime}",
                    },
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: Tone.quiet.color),
                  ),
                ),
                if (state is Up)
                  GlyphButton(
                    glyph: Glyph.add,
                    onTap: () => unawaited(askForProject(context, name)),
                  ),
              ],
            ),
          ),
          const UsageCard(onlyKnown: true),
          const PlanCards(),
          if (projects.isEmpty && state is Up)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(
                "No projects yet: + adds one.",
                style: TextStyle(fontSize: 13, color: Tone.quiet.color),
              ),
            ),
          for (final (:project, :depth) in projects.nested(
            closed: (project) => folded.contains("$name/${project.id}"),
          ))
            Padding(
              padding: EdgeInsets.only(left: depth * 16),
              child: ProjectFolder(
                machine: name,
                project: project,
                open: !folded.contains("$name/${project.id}"),
                onFold: () => onFold?.call("$name/${project.id}"),
              ),
            ),
        ],
      ),
    );
  }
}

/// A project as a folder: tapping its row opens or closes it; open, its
/// tabs follow as outlined cards.
class ProjectFolder extends StatelessWidget {
  const ProjectFolder({
    required this.machine,
    required this.project,
    required this.open,
    required this.onFold,
    super.key,
  });

  final String machine;
  final Project project;
  final bool open;
  final VoidCallback onFold;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Press(
        onTap: onFold,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(8)),
        child: SizedBox(
          height: 40,
          child: Row(
            spacing: 6,
            children: [
              Disclosure(open: open, onTap: onFold),
              Expanded(
                child: Text(
                  project.name,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Tone.text.color,
                  ),
                ),
              ),
              RunningIn(projects: [project]),
              GlyphButton(
                glyph: Glyph.add,
                small: true,
                onTap: () => unawaited(askForTab(context, machine, project)),
              ),
            ],
          ),
        ),
      ),
      if (open)
        Padding(
          padding: const EdgeInsets.only(left: 22, bottom: 6),
          child: _Tabs(machine: machine, project: project),
        ),
    ],
  );
}

/// The project's tabs, but for those that wait for the owner, which stand
/// first on the screen.
class _Tabs extends Watch<IMap<String, Transcript>, ISet<String>> {
  const _Tabs({required this.machine, required this.project});

  final String machine;
  final Project project;

  @override
  Store<IMap<String, Transcript>> get store => transcripts;

  @override
  ISet<String> pick(IMap<String, Transcript> value) =>
      value.awaiting([project]);

  @override
  Widget show(BuildContext context, ISet<String> value) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 6,
    children: [
      for (final tab in project.listedTabs)
        if (!value.contains(tab.id))
          TabCardOutline(
            tab: tab,
            onTap: () => unawaited(
              context.router.push(PhoneTabRoute(machine: machine, tab: tab.id)),
            ),
          ),
    ],
  );
}

/// One tab on the phone's home: an outlined card, never shown as selected,
/// with the tab's kind, name and marks.
class TabCardOutline extends StatelessWidget {
  const TabCardOutline({required this.tab, required this.onTap, super.key});

  final Tab tab;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Container(
    height: 46,
    alignment: Alignment.centerLeft,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(11),
      border: Border.all(color: Tone.edge.color),
    ),
    child: TabFace(tab: tab, focused: false, onTap: onTap),
  );
}
