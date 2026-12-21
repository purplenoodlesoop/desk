import "dart:async";

import "package:auto_route/auto_route.dart";
import "package:desk/app/motion.dart";
import "package:desk/app/press.dart";
import "package:desk/app/tone.dart";
import "package:desk/attention/store/notifier.dart";
import "package:desk/attention/store/report.dart";
import "package:desk/claude/store/actions.dart";
import "package:desk/claude/store/composers.dart";
import "package:desk/claude/store/composing.dart";
import "package:desk/claude/store/jumps.dart";
import "package:desk/claude/store/transcripts.dart";
import "package:desk/keyboard/model/command.dart";
import "package:desk/keyboard/store/commands.dart";
import "package:desk/keyboard/store/focus_follow.dart";
import "package:desk/keyboard/store/overlays.dart";
import "package:desk/keyboard/widget/shortcut_sheet.dart";
import "package:desk/link/model/link.dart";
import "package:desk/link/store/calls.dart";
import "package:desk/link/store/link.dart";
import "package:desk/link/widget/disconnected.dart";
import "package:desk/palette/store/palette.dart";
import "package:desk/palette/widget/palette.dart";
import "package:desk/shell/store/shells.dart";
import "package:desk/status/store/status.dart";
import "package:desk/workspace/model/shown.dart";
import "package:desk/workspace/model/sidebar_width.dart";
import "package:desk/workspace/store/actions.dart";
import "package:desk/workspace/store/sessions.dart";
import "package:desk/workspace/store/shown_sidebar.dart";
import "package:desk/workspace/store/sidebar_drag.dart";
import "package:desk/workspace/store/sidebar_reveal.dart";
import "package:desk/workspace/store/tab_actions.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:desk/workspace/widget/floating_sidebar.dart";
import "package:desk/workspace/widget/new_tab_sheet.dart";
import "package:desk/workspace/widget/sidebar.dart";
import "package:desk/workspace/widget/split_view.dart";
import "package:desk/workspace/widget/tab_card.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

@RoutePage()
class WindowScreen extends StatelessWidget {
  const WindowScreen({super.key});

  @override
  Widget build(BuildContext context) {
    for (final background in [
      fault,
      workspace,
      status,
      transcripts,
      shells,
      composers,
      composing,
      models,
      claudeActions,
      workspaceActions,
      closingTab,
      commands,
      sessions,
      paletteSelection,
      notifier,
      viewReport,
      focusFollower,
      sidebarDrag,
      sidebarReveal,
      jumps,
    ]) {
      context.state(background, listen: false);
    }
    return ColoredBox(
      color: Tone.ground.color,
      child: const Stack(
        children: [
          Positioned.fill(
            child: Padding(
              padding: EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Sidebar(),
                  Expanded(child: _Main()),
                ],
              ),
            ),
          ),
          Positioned.fill(child: FloatingSidebar()),
          Palette(),
          ShortcutSheet(),
        ],
      ),
    );
  }
}

class _Main extends StatelessWidget {
  const _Main();

  static const clearOfButtons = 16.0;

  @override
  Widget build(BuildContext context) {
    final state = context.state(link);
    if (state is! Up) {
      return Disconnected(link: state);
    }
    return AnimatedPadding(
      duration: Motion.fold.duration,
      curve: Motion.curve,
      padding: EdgeInsets.only(
        top: context.state(shownSidebar).pinned ? 0 : _Main.clearOfButtons,
      ),
      child: const ShownTabs(),
    );
  }
}

/// The tabs on screen as one split (or the zoomed tab alone), with the new
/// tab sheet over them when it is open.
class ShownTabs extends StatelessWidget {
  const ShownTabs({super.key});

  @override
  Widget build(BuildContext context) {
    final shown = context.state(workspace);
    final split = shown.shownSplit;
    final sheetFor = shown.project(context.state(newTabFor) ?? "");
    return Stack(
      children: [
        Positioned.fill(
          child: split == null
              ? _Empty(hasProjects: shown.projects.isNotEmpty)
              : SplitView(
                  split: split,
                  gap: 10,
                  leaf: (id) => TabCard(tabId: id),
                ),
        ),
        if (sheetFor != null)
          Positioned(
            top: 0,
            left: 0,
            child: TapRegion(
              onTapOutside: (_) => unawaited(context.fire(newTabClosed, null)),
              child: NewTabSheet(project: sheetFor),
            ),
          ),
      ],
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.hasProjects});

  final bool hasProjects;

  @override
  Widget build(BuildContext context) => Center(
    child: hasProjects
        ? Text(
            "Choose a project in the sidebar",
            style: TextStyle(fontSize: 13, color: Tone.muted.color),
          )
        : Press(
            onTap: () => unawaited(context.fire(commanded, Command.addProject)),
            child: Text(
              "Add a project to start · ${Command.addProject.keys}",
              style: TextStyle(fontSize: 13, color: Tone.muted.color),
            ),
          ),
  );
}
