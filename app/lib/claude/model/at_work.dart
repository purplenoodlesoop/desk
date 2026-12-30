import "package:desk/claude/model/runs.dart";
import "package:desk/claude/model/transcript.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/workspace/model/tab_labels.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

/// What runs in a tab now: its main session, and beside that its subagents,
/// shells, monitors and workflows. A main session can be done and wait for
/// the others.
typedef AtWork = ({bool main, int count, String words});

extension Asks on Tab {
  /// It waits for an answer of the owner.
  bool get asks =>
      attention == Attention.ATTENTION_NEEDS_YOU ||
      activity == Activity.ACTIVITY_WAITING;
}

extension StateAtWork on ClaudeTabState {
  bool get _main =>
      failure.isEmpty &&
      (turn == TurnState.TURN_STATE_WORKING ||
          turn == TurnState.TURN_STATE_STARTING);

  AtWork get atWork {
    final beside = runs.where((run) => run.live);
    return (
      main: _main,
      count: beside.length + (_main ? 1 : 0),
      words: [
        if (_main) "main session",
        if (beside.isNotEmpty) beside.counted,
      ].join(" · "),
    );
  }

  /// It goes on by itself: Claude hears when its subagents are done. A shell
  /// may run for ever, as a server does, so it holds nothing up.
  bool get _goesOn =>
      _main ||
      runs.any(
        (run) =>
            run.live &&
            (run.kind == RunKind.RUN_KIND_AGENT ||
                run.kind == RunKind.RUN_KIND_WORKFLOW),
      );
}

extension TabsAtWork on IMap<String, Transcript> {
  AtWork atWork(Tab tab) =>
      this[tab.id]?.known?.atWork ??
      (tab.activity == Activity.ACTIVITY_WORKING
          ? (main: true, count: 1, words: "main session")
          : (main: false, count: 0, words: ""));

  /// All that runs in the project's tabs, as the numbers beside them add up.
  int running(Project project) =>
      project.listedTabs.fold(0, (sum, tab) => sum + atWork(tab).count);

  /// Whether the tab waits for the owner: it asks something, or it is done
  /// and they have not seen it.
  bool awaitsOwner(Tab tab) =>
      tab.asks ||
      (tab.attention == Attention.ATTENTION_UNSEEN &&
          !(this[tab.id]?.known?._goesOn ??
              tab.activity == Activity.ACTIVITY_WORKING));

  /// Which of the tabs that the sidebar lists wait for the owner. Not those of
  /// a program: it hears itself how they end, and has its own way to ask.
  ISet<String> awaiting(Iterable<Project> projects) => projects
      .expand((project) => project.listedTabs)
      .where((tab) => !tab.ofProgram && awaitsOwner(tab))
      .map((tab) => tab.id)
      .toISet();
}
