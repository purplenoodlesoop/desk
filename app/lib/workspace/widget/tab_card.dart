import "dart:async";

import "package:desk/app/motion.dart";
import "package:desk/app/ring.dart";
import "package:desk/app/tone.dart";
import "package:desk/claude/widget/claude_card.dart";
import "package:desk/gen/desk/v1/layout.pb.dart" as layout;
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/shell/widget/shell_card.dart";
import "package:desk/workspace/model/shown.dart";
import "package:desk/workspace/store/hovered_pane.dart";
import "package:desk/workspace/store/tab_actions.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

/// A tab on screen, from any project.
class TabCard extends StatelessWidget {
  const TabCard({required this.tabId, super.key});

  final String tabId;

  @override
  Widget build(BuildContext context) {
    final snapshot = context.state(workspace);
    final project = snapshot.projectOfTab(tabId);
    final tab = project?.tab(tabId);
    if (project == null || tab == null) {
      return const SizedBox.shrink();
    }
    return MouseRegion(
      onEnter: (_) => unawaited(context.fire(paneHovered, (tabId, true))),
      onExit: (_) => unawaited(context.fire(paneHovered, (tabId, false))),
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) {
          if (snapshot.focusedTab != tabId) {
            unawaited(context.fire(tabFocused, tabId));
          }
        },
        child: Stack(
          children: [
            Positioned.fill(
              child: tab.kind == TabKind.TAB_KIND_SHELL
                  ? ShellCard(project: project, tab: tab)
                  : ClaudeCard(project: project, tab: tab),
            ),
            Positioned.fill(child: _PaneFrame(tabId: tabId)),
            for (final edge in const [
              layout.Edge.EDGE_LEFT,
              layout.Edge.EDGE_RIGHT,
              layout.Edge.EDGE_ABOVE,
              layout.Edge.EDGE_BELOW,
            ])
              _EdgeZone(target: tabId, edge: edge),
          ],
        ),
      ),
    );
  }
}

/// The focused tab's accent frame, drawn while more than one tab shows.
class _PaneFrame extends StatelessWidget {
  const _PaneFrame({required this.tabId});

  final String tabId;

  @override
  Widget build(BuildContext context) {
    final snapshot = context.state(workspace);
    final framed =
        snapshot.focusedTab == tabId && snapshot.shownTabs.length > 1;
    return IgnorePointer(
      child: AnimatedContainer(
        duration: Motion.frame.duration,
        curve: Motion.curve,
        decoration: Tone.accent.color
            .withValues(alpha: framed ? 1 : 0)
            .inset(12, 1.5),
      ),
    );
  }
}

/// Dropping a tab here, from any project, splits this tab on that edge.
class _EdgeZone extends StatelessWidget {
  const _EdgeZone({required this.target, required this.edge});

  final String target;
  final layout.Edge edge;

  @override
  Widget build(BuildContext context) {
    final target = DragTarget<String>(
      onWillAcceptWithDetails: (details) =>
          details.data != this.target &&
          context.state(workspace, listen: false).tab(details.data) != null,
      onAcceptWithDetails: (details) =>
          unawaited(context.fire(tabSplit, (details.data, this.target, edge))),
      builder: (context, candidates, _) => IgnorePointer(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 90),
          decoration: BoxDecoration(
            color: candidates.isEmpty
                ? Colors.transparent
                : Tone.accent.color.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
    return switch (edge) {
      layout.Edge.EDGE_LEFT => Positioned(
        left: 0,
        top: 0,
        bottom: 0,
        width: 72,
        child: target,
      ),
      layout.Edge.EDGE_RIGHT => Positioned(
        right: 0,
        top: 0,
        bottom: 0,
        width: 72,
        child: target,
      ),
      layout.Edge.EDGE_ABOVE => Positioned(
        left: 72,
        right: 72,
        top: 0,
        height: 72,
        child: target,
      ),
      _ => Positioned(
        left: 72,
        right: 72,
        bottom: 0,
        height: 72,
        child: target,
      ),
    };
  }
}
