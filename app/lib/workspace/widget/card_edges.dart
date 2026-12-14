import "dart:async";

import "package:desk/app/motion.dart";
import "package:desk/app/tone.dart";
import "package:desk/gen/desk/v1/layout.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/workspace/model/project_drag.dart";
import "package:desk/workspace/store/actions.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

class CardEdges extends StatelessWidget {
  const CardEdges({required this.projectId, super.key});

  final String projectId;

  static const double reach = 96;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      for (final edge in const [
        Edge.EDGE_LEFT,
        Edge.EDGE_RIGHT,
        Edge.EDGE_ABOVE,
        Edge.EDGE_BELOW,
      ])
        _Zone(projectId: projectId, edge: edge),
    ],
  );
}

class _Zone extends StatelessWidget {
  const _Zone({required this.projectId, required this.edge});

  final String projectId;
  final Edge edge;

  @override
  Widget build(BuildContext context) {
    final target = DragTarget<ProjectDrag>(
      onWillAcceptWithDetails: (details) => details.data.id != projectId,
      onAcceptWithDetails: (details) => unawaited(
        context.fire(
          projectPlaced,
          OpenCardRequest(
            edge: edge,
            projectId: details.data.id,
            besideProjectId: projectId,
          ),
        ),
      ),
      builder: (context, candidates, _) => IgnorePointer(
        child: AnimatedContainer(
          duration: Motion.press.duration,
          curve: Motion.curve,
          decoration: BoxDecoration(
            color: candidates.isEmpty
                ? Colors.transparent
                : Tone.accent.color.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
    const reach = CardEdges.reach;
    return switch (edge) {
      Edge.EDGE_LEFT => Positioned(
        left: 0,
        top: 0,
        bottom: 0,
        width: reach,
        child: target,
      ),
      Edge.EDGE_RIGHT => Positioned(
        right: 0,
        top: 0,
        bottom: 0,
        width: reach,
        child: target,
      ),
      Edge.EDGE_ABOVE => Positioned(
        left: reach,
        right: reach,
        top: 0,
        height: reach,
        child: target,
      ),
      _ => Positioned(
        left: reach,
        right: reach,
        bottom: 0,
        height: reach,
        child: target,
      ),
    };
  }
}
