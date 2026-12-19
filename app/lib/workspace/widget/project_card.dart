import "dart:async";

import "package:desk/app/glyph.dart";
import "package:desk/app/motion.dart";
import "package:desk/app/ring.dart";
import "package:desk/app/tone.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/keyboard/model/aim.dart";
import "package:desk/keyboard/model/command.dart";
import "package:desk/keyboard/store/overlays.dart";
import "package:desk/keyboard/widget/command_button.dart";
import "package:desk/keyboard/widget/command_entry.dart";
import "package:desk/workspace/model/folder.dart";
import "package:desk/workspace/model/shown.dart";
import "package:desk/workspace/store/actions.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:desk/workspace/widget/card_edges.dart";
import "package:desk/workspace/widget/new_tab_sheet.dart";
import "package:desk/workspace/widget/split_view.dart";
import "package:desk/workspace/widget/tab_card.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

class ProjectCard extends StatelessWidget {
  const ProjectCard({required this.projectId, super.key});

  final String projectId;

  @override
  Widget build(BuildContext context) {
    final snapshot = context.state(workspace);
    final project = snapshot.project(projectId);
    if (project == null) {
      return const SizedBox.shrink();
    }
    final focused = snapshot.window.focusedProject == projectId;
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) {
        if (!focused) {
          unawaited(context.fire(cardFocused, projectId));
        }
      },
      child: AnimatedContainer(
        duration: Motion.hover.duration,
        curve: Motion.curve,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Tone.card.color,
          borderRadius: BorderRadius.circular(16),
          boxShadow: focused
              ? Tone.accent.color.ring(1.5)
              : Tone.edge.color.ring(),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 10,
                children: [
                  _Header(project: project),
                  Expanded(child: _Body(project: project)),
                ],
              ),
            ),
            Positioned.fill(child: CardEdges(projectId: project.id)),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.project});

  final Project project;

  @override
  Widget build(BuildContext context) => MenuAnchor(
    menuChildren: [
      CommandEntry(command: Command.closeCard, aim: Aim.card(project.id)),
    ],
    builder: (context, menu, _) => GestureDetector(
      behavior: HitTestBehavior.opaque,
      onSecondaryTapDown: (details) =>
          menu.open(position: details.localPosition),
      child: SizedBox(
        height: 26,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(
            spacing: 10,
            children: [
              Text(
                project.name,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Expanded(
                child: Text(
                  project.folder.abbreviated,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: Tone.quiet.color),
                ),
              ),
              _CardActions(
                aim: Aim.card(project.id),
                zoomed:
                    context.state(workspace).window.zoomedProject == project.id,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _CardActions extends StatelessWidget {
  const _CardActions({required this.aim, required this.zoomed});

  final Aim aim;
  final bool zoomed;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 2,
    children: [
      CommandButton(command: Command.cardRight, glyph: Glyph.right, aim: aim),
      CommandButton(command: Command.cardBelow, glyph: Glyph.below, aim: aim),
      CommandButton(
        command: Command.zoomCard,
        glyph: zoomed ? Glyph.unzoom : Glyph.zoom,
        active: zoomed,
        label: zoomed ? "Unzoom" : null,
        aim: aim,
      ),
      CommandButton(command: Command.closeCard, glyph: Glyph.close, aim: aim),
    ],
  );
}

class _Body extends StatelessWidget {
  const _Body({required this.project});

  final Project project;

  @override
  Widget build(BuildContext context) {
    final shown = project.shown;
    final sheet = context.state(newTabFor) == project.id;
    if (shown == null) {
      return Align(
        alignment: Alignment.topLeft,
        child: NewTabSheet(project: project),
      );
    }
    return Stack(
      children: [
        Positioned.fill(
          child: SplitView(
            split: shown,
            gap: 8,
            leaf: (id) => TabCard(project: project, tabId: id),
          ),
        ),
        if (sheet)
          Positioned(
            top: 0,
            left: 0,
            child: TapRegion(
              onTapOutside: (_) => unawaited(context.fire(newTabClosed, null)),
              child: NewTabSheet(project: project),
            ),
          ),
      ],
    );
  }
}
