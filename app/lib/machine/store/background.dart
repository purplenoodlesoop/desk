import "package:caffeine/caffeine.dart";
import "package:desk/attention/store/notifier.dart";
import "package:desk/attention/store/report.dart";
import "package:desk/claude/store/actions.dart";
import "package:desk/claude/store/composers.dart";
import "package:desk/claude/store/composing.dart";
import "package:desk/claude/store/jumps.dart";
import "package:desk/claude/store/transcripts.dart";
import "package:desk/keyboard/store/commands.dart";
import "package:desk/keyboard/store/focus_follow.dart";
import "package:desk/link/store/calls.dart";
import "package:desk/machine/store/screen.dart";
import "package:desk/palette/store/palette.dart";
import "package:desk/shell/store/shells.dart";
import "package:desk/status/store/claude_news.dart";
import "package:desk/status/store/status.dart";
import "package:desk/workspace/store/actions.dart";
import "package:desk/workspace/store/sessions.dart";
import "package:desk/workspace/store/sidebar_drag.dart";
import "package:desk/workspace/store/sidebar_reveal.dart";
import "package:desk/workspace/store/tab_actions.dart";
import "package:desk/workspace/store/workspace.dart";

/// Wakes the stores a machine's window needs before its link brings the
/// first events, since an event reaches only stores already alive.
/// Notifications of tabs are this Mac's alone; what is told of Claude Code is
/// told of every machine's.
extension Waking on Scope {
  void wake({required bool here}) => <Store<Object?>>[
    fault,
    lagging,
    underway,
    workspace,
    status,
    claudeNews,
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
    if (here) ...[notifier, screenFeed],
    viewReport,
    focusFollower,
    sidebarDrag,
    sidebarReveal,
    jumps,
  ].forEach(read);
}
