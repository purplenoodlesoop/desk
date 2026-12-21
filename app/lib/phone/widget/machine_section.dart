import "dart:async";

import "package:auto_route/auto_route.dart";
import "package:desk/app/tone.dart";
import "package:desk/app/when.dart";
import "package:desk/link/model/link.dart";
import "package:desk/link/store/link.dart";
import "package:desk/phone/phone_router.gr.dart";
import "package:desk/workspace/model/tab_labels.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:desk/workspace/widget/counts.dart";
import "package:desk/workspace/widget/tab_face.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

/// One machine on the phone: its name and whether it answers, then its
/// projects with the tabs the sidebar lists. A tab opens full screen.
class MachineSection extends StatelessWidget {
  const MachineSection({required this.name, super.key});

  final String name;

  @override
  Widget build(BuildContext context) {
    final state = context.state(link);
    final projects = context
        .state(workspace)
        .projects
        .where((project) => project.listedTabs.isNotEmpty);
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
            child: Row(
              spacing: 8,
              children: [
                Text(
                  name,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Tone.bright.color,
                  ),
                ),
                Text(switch (state) {
                  Up() => "",
                  Connecting() => "connecting…",
                  Down(:final since) => "offline since ${since.weekdayTime}",
                }, style: TextStyle(fontSize: 12, color: Tone.quiet.color)),
              ],
            ),
          ),
          for (final project in projects) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 2),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      project.name,
                      style: TextStyle(fontSize: 13, color: Tone.muted.color),
                    ),
                  ),
                  ProjectCounts(project: project),
                ],
              ),
            ),
            for (final tab in project.listedTabs)
              SizedBox(
                height: 40,
                child: Center(
                  child: TabFace(
                    tab: tab,
                    focused: false,
                    onTap: () => unawaited(
                      context.router.push(
                        PhoneTabRoute(machine: name, tab: tab.id),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
