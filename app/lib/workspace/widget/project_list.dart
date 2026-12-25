import "package:desk/app/motion.dart";
import "package:desk/app/scroll/smooth_scroll.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/link/model/link.dart";
import "package:desk/link/store/link.dart";
import "package:desk/workspace/model/folding.dart";
import "package:desk/workspace/model/shown.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:desk/workspace/widget/project_row.dart";
import "package:desk/workspace/widget/tab_tree.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

class ProjectList extends StatelessWidget {
  const ProjectList({super.key});

  @override
  Widget build(BuildContext context) {
    final snapshot = context.state(workspace);
    if (context.state(link) is! Up) {
      return const SizedBox.shrink();
    }
    final ids = snapshot.projects.map((project) => project.id).toIList();
    final tree = snapshot.projects.tree;
    return SmoothScroll(
      builder: (context, controller) => ListView.builder(
        controller: controller,
        itemCount: tree.length,
        itemBuilder: (context, index) {
          final (:project, :depth) = tree[index];
          return ProjectEntry(
            key: ValueKey(project.id),
            project: project,
            depth: depth,
            order: ids,
            look: snapshot.lookOf(project.id),
          );
        },
      ),
    );
  }
}

class ProjectEntry extends StatelessWidget {
  const ProjectEntry({
    required this.project,
    required this.order,
    required this.look,
    this.depth = 0,
    super.key,
  });

  final Project project;

  /// How many projects this one's folder lies inside.
  final int depth;

  static const step = 14.0;
  final IList<String> order;
  final RowLook look;

  @override
  Widget build(BuildContext context) {
    final listed = project.listsTabs(shown: look != RowLook.hidden);
    return Padding(
      padding: EdgeInsets.only(left: depth * step, bottom: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ProjectRow(
            project: project,
            look: look,
            order: order,
            listed: listed,
          ),
          AnimatedSize(
            duration: Motion.fold.duration,
            curve: Motion.curve,
            alignment: Alignment.topCenter,
            child: listed
                ? TabTree(project: project, focused: look == RowLook.focused)
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

extension Looks on WorkspaceSnapshot {
  RowLook lookOf(String id) {
    final shown = shownProjects.contains(id);
    if (!shown) {
      return RowLook.hidden;
    }
    return id == focusedProject?.id ? RowLook.focused : RowLook.shown;
  }
}
