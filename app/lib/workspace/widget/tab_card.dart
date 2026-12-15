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

class TabCard extends StatelessWidget {
  const TabCard({required this.project, required this.tabId, super.key});

  final Project project;
  final String tabId;

  @override
  Widget build(BuildContext context) {
    final tab = project.tab(tabId);
    if (tab == null) {
      return const SizedBox.shrink();
    }
    return MouseRegion(
      onEnter: (_) => unawaited(context.fire(paneHovered, (tabId, true))),
      onExit: (_) => unawaited(context.fire(paneHovered, (tabId, false))),
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) {
          if (project.focusedTab != tabId) {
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
            Positioned.fill(
              child: _PaneFrame(project: project, tabId: tabId),
            ),
            for (final edge in const [
              layout.Edge.EDGE_LEFT,
              layout.Edge.EDGE_RIGHT,
              layout.Edge.EDGE_ABOVE,
              layout.Edge.EDGE_BELOW,
            ])
              _EdgeZone(project: project, target: tabId, edge: edge),
          ],
        ),
      ),
    );
  }
}

class _PaneFrame extends StatelessWidget {
  const _PaneFrame({required this.project, required this.tabId});

  final Project project;
  final String tabId;

  @override
  Widget build(BuildContext context) {
    final cardFocused =
        context.state(workspace).window.focusedProject == project.id;
    final framed = project.focusedTab == tabId && project.shownTabs.length > 1;
    final color = cardFocused
        ? Tone.accent.color
        : Tone.accent.color.withValues(alpha: 0.35);
    return IgnorePointer(
      child: AnimatedContainer(
        duration: Motion.frame.duration,
        curve: Motion.curve,
        decoration: color
            .withValues(alpha: framed ? color.a : 0)
            .inset(12, 1.5),
      ),
    );
  }
}

class _EdgeZone extends StatelessWidget {
  const _EdgeZone({
    required this.project,
    required this.target,
    required this.edge,
  });

  final Project project;
  final String target;
  final layout.Edge edge;

  @override
  Widget build(BuildContext context) {
    final target = DragTarget<String>(
      onWillAcceptWithDetails: (details) =>
          details.data != this.target && project.tab(details.data) != null,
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
