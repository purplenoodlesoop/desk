import "package:desk/app/hover.dart";
import "package:desk/app/menu.dart";
import "package:desk/app/menu_entry.dart";
import "package:desk/app/motion.dart";
import "package:desk/app/press.dart";
import "package:desk/app/scroll/smooth_scroll.dart";
import "package:desk/app/tone.dart";
import "package:desk/app/when.dart";
import "package:desk/keyboard/store/commands.dart";
import "package:desk/link/model/link.dart";
import "package:desk/link/store/link.dart";
import "package:desk/machine/widget/machine_set.dart";
import "package:desk/workspace/model/folding.dart";
import "package:desk/workspace/model/sidebar_width.dart";
import "package:desk/workspace/store/actions.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:desk/workspace/widget/counts.dart";
import "package:desk/workspace/widget/disclosure.dart";
import "package:desk/workspace/widget/project_list.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

/// The sidebar's tree: this Mac's projects alone, or with several machines
/// each machine a folder of its projects, as each project is of its tabs.
/// Which machines are folded is the window's, kept by this Mac.
class MachineList extends StatelessWidget {
  const MachineList({super.key});

  @override
  Widget build(BuildContext context) {
    final set = MachineSet.of(context);
    if (set == null || !set.several) {
      return const ProjectList();
    }
    final sidebar = context.state(workspace).sidebar;
    return SmoothScroll(
      builder: (context, controller) => ListView(
        controller: controller,
        children: [
          for (final machine in set.machines)
            OnMachine(
              key: ValueKey(machine.name),
              machine: machine,
              child: MachineFolder(
                name: machine.name,
                open: !sidebar.foldedMachines.contains(machine.name),
                onFold: () =>
                    set.app.fire(sidebarSet, sidebar.folding(machine.name)),
              ),
            ),
        ],
      ),
    );
  }
}

class MachineFolder extends StatelessWidget {
  const MachineFolder({
    required this.name,
    required this.open,
    required this.onFold,
    super.key,
  });

  final String name;
  final bool open;
  final VoidCallback onFold;

  @override
  Widget build(BuildContext context) {
    final snapshot = context.state(workspace);
    final state = context.state(link);
    final ids = snapshot.projects.map((project) => project.id).toIList();
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _MachineRow(name: name, open: open, link: state, onFold: onFold),
          AnimatedSize(
            duration: Motion.fold.duration,
            curve: Motion.curve,
            alignment: Alignment.topCenter,
            child: open
                ? IgnorePointer(
                    ignoring: state is Down,
                    child: Opacity(
                      opacity: state is Down ? 0.55 : 1,
                      child: Padding(
                        padding: const EdgeInsets.only(left: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final (:project, :depth)
                                in snapshot.projects.tree)
                              ProjectEntry(
                                key: ValueKey(project.id),
                                project: project,
                                depth: depth,
                                order: ids,
                                look: snapshot.lookOf(project.id),
                              ),
                          ],
                        ),
                      ),
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

class _MachineRow extends StatelessWidget {
  const _MachineRow({
    required this.name,
    required this.open,
    required this.link,
    required this.onFold,
  });

  final String name;
  final bool open;
  final Link link;
  final VoidCallback onFold;

  @override
  Widget build(BuildContext context) {
    void add() => context.fire(folderWanted, null);
    return Hover(
      builder: (context, hovered) => Menu(
        entries: [MenuEntry(onPressed: add, child: const Text("Add project"))],
        builder: (context, menu, _) => Press(
          onTap: onFold,
          onSecondaryTapDown: (details) =>
              menu.open(position: details.localPosition),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(9)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 10, 4),
            child: Row(
              spacing: 4,
              children: [
                Disclosure(open: open, onTap: onFold),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: Tone.text.color,
                        ),
                      ),
                      if (link case Down(:final since))
                        Text(
                          "offline since ${since.sent(DateTime.now())}",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Tone.quiet.color,
                          ),
                        ),
                    ],
                  ),
                ),
                Stack(
                  alignment: Alignment.centerRight,
                  children: [
                    Reveal(
                      shown: !hovered && link is! Down,
                      child: RunningIn(
                        projects: context.state(workspace).projects,
                      ),
                    ),
                    Reveal(
                      shown: hovered,
                      child: Press(
                        onTap: add,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: SizedBox(
                          width: 22,
                          height: 22,
                          child: Center(
                            child: Text(
                              "+",
                              style: TextStyle(
                                fontSize: 14,
                                color: Tone.muted.color,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
