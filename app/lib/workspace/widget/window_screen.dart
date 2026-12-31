import "package:auto_route/auto_route.dart";
import "package:desk/app/motion.dart";
import "package:desk/app/press.dart";
import "package:desk/app/tone.dart";
import "package:desk/keyboard/model/command.dart";
import "package:desk/keyboard/store/commands.dart";
import "package:desk/keyboard/store/overlays.dart";
import "package:desk/keyboard/widget/shortcut_sheet.dart";
import "package:desk/link/model/link.dart";
import "package:desk/link/store/link.dart";
import "package:desk/link/widget/call_note.dart";
import "package:desk/link/widget/disconnected.dart";
import "package:desk/machine/model/remote_tab.dart";
import "package:desk/machine/store/background.dart";
import "package:desk/machine/widget/folder_sheet.dart";
import "package:desk/machine/widget/machine_set.dart";
import "package:desk/machine/widget/remote_pane.dart";
import "package:desk/palette/widget/palette.dart";
import "package:desk/status/widget/claude_news_lines.dart";
import "package:desk/workspace/model/shown.dart";
import "package:desk/workspace/model/sidebar_width.dart";
import "package:desk/workspace/store/shown_sidebar.dart";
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
    Caffeine.of(context).wake(here: true);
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
          OnActive(child: Palette()),
          OnActive(child: ShortcutSheet()),
          OnEach(child: FolderSheet()),
        ],
      ),
    );
  }
}

class _Main extends StatelessWidget {
  const _Main();

  @override
  Widget build(BuildContext context) {
    final pinned = context.state(shownSidebar).pinned;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClaudeNewsLines(
          padding: EdgeInsets.only(
            left: pinned ? 0 : _Shown.besideButtons,
            bottom: 10,
          ),
        ),
        // The sidebar tells it where it is in sight.
        if (!pinned)
          const Padding(
            padding: EdgeInsets.only(left: _Shown.besideButtons),
            child: OnActive(child: CallNote()),
          ),
        Expanded(child: _Shown(pinned: pinned)),
      ],
    );
  }
}

class _Shown extends StatelessWidget {
  const _Shown({required this.pinned});

  final bool pinned;

  static const clearOfButtons = 16.0;
  static const besideButtons = 64.0;

  @override
  Widget build(BuildContext context) {
    final state = context.state(link);
    if (state is! Up) {
      return Disconnected(link: state);
    }
    return AnimatedPadding(
      duration: Motion.fold.duration,
      curve: Motion.curve,
      padding: EdgeInsets.only(top: pinned ? 0 : _Shown.clearOfButtons),
      child: const ShownTabs(),
    );
  }
}

/// The tabs on screen as one split (or the zoomed tab alone), tabs of any
/// machine side by side, with a machine's new tab sheet over them when it is
/// open.
class ShownTabs extends StatelessWidget {
  const ShownTabs({super.key});

  @override
  Widget build(BuildContext context) {
    final shown = context.state(workspace);
    final split = shown.shownSplit;
    return Stack(
      children: [
        Positioned.fill(
          child: split == null
              ? _Empty(hasProjects: shown.projects.isNotEmpty)
              : SplitView(
                  split: split,
                  gap: 10,
                  leaf: (id) => switch (remoteTabOf(id)) {
                    null => TabCard(tabId: id),
                    final remote => RemotePane(remote: remote),
                  },
                ),
        ),
        const Positioned(top: 0, left: 0, child: OnEach(child: _NewTab())),
      ],
    );
  }
}

class _NewTab extends StatelessWidget {
  const _NewTab();

  @override
  Widget build(BuildContext context) {
    final sheetFor = context
        .state(workspace)
        .project(context.state(newTabFor) ?? "");
    if (sheetFor == null) {
      return const SizedBox.shrink();
    }
    return TapRegion(
      onTapOutside: (_) => context.fire(newTabClosed, null),
      child: NewTabSheet(project: sheetFor),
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
            onTap: () => context.fire(commanded, Command.addProject),
            child: Text(
              "Add a project to start · ${Command.addProject.keys}",
              style: TextStyle(fontSize: 13, color: Tone.muted.color),
            ),
          ),
  );
}
