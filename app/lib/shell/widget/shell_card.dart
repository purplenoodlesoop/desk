import "package:desk/app/family.dart";
import "package:desk/app/tone.dart";
import "package:desk/claude/widget/find_bar.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/keyboard/model/command.dart";
import "package:desk/keyboard/store/overlays.dart";
import "package:desk/shell/model/feed.dart";
import "package:desk/shell/store/shells.dart";
import "package:desk/shell/widget/terminal_look.dart";
import "package:desk/workspace/widget/marks.dart";
import "package:desk/workspace/widget/pane_actions.dart";
import "package:flterm/flterm.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart" hide Tab;

class ShellCard extends StatelessWidget {
  const ShellCard({
    required this.project,
    required this.tab,
    this.bare = false,
    super.key,
  });

  final Project project;
  final Tab tab;

  /// Full screen with no frame, as on the phone: no rounded corners or ring.
  final bool bare;

  @override
  Widget build(BuildContext context) {
    final feed = context.state(shells)[tab.id];
    final searching = context.state(finding).containsKey(tab.id);
    final focused = project.focusedTab == tab.id;
    final exited = switch (feed) {
      Live(exited: true, :final exitCode) => " · exited $exitCode",
      _ => "",
    };
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: TerminalLook.ground,
        borderRadius: BorderRadius.circular(bare ? 0 : 12),
      ),
      foregroundDecoration:
          !bare && tab.attention == Attention.ATTENTION_NEEDS_YOU
          ? BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Tone.amberRing.color),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 36,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                spacing: 8,
                children: [
                  KindMark(
                    kind: TabKind.TAB_KIND_SHELL,
                    color: Tone.muted.color,
                  ),
                  Flexible(
                    flex: 2,
                    child: TabTitle(project: project, tab: tab),
                  ),
                  Expanded(
                    child: Text(
                      "Shell$exited",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: Tone.quiet.color),
                    ),
                  ),
                  PaneActions(project: project, tab: tab.id),
                ],
              ),
            ),
          ),
          if (searching && feed != null)
            ListenableBuilder(
              listenable: feed.controller.search,
              builder: (context, _) => FindBar(
                tab: tab.id,
                count: feed.controller.search.totalMatches == 0
                    ? ""
                    : "${(feed.controller.search.selectedIndex ?? 0) + 1}/"
                          "${feed.controller.search.totalMatches}",
                onNext: feed.controller.search.next,
                onPrevious: feed.controller.search.previous,
              ),
            ),
          Expanded(
            child: feed == null
                ? const SizedBox.shrink()
                : TerminalView(
                    key: ObjectKey(feed.controller),
                    controller: feed.controller,
                    focusNode: feed.node,
                    autofocus: focused && !searching,
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
                    theme: Family.mono.terminal,
                    shortcuts: Command.overTerminal,
                  ),
          ),
        ],
      ),
    );
  }
}
