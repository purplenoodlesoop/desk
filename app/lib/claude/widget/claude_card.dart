import "package:desk/app/motion.dart";
import "package:desk/app/tone.dart";
import "package:desk/app/when.dart";
import "package:desk/claude/model/threads.dart";
import "package:desk/claude/model/transcript.dart";
import "package:desk/claude/widget/composer_box.dart";
import "package:desk/claude/widget/find_bar.dart";
import "package:desk/claude/widget/header.dart";
import "package:desk/claude/widget/loading_note.dart";
import "package:desk/claude/widget/refused.dart";
import "package:desk/claude/widget/tab_watch.dart";
import "package:desk/claude/widget/task_list.dart";
import "package:desk/claude/widget/transcript_list.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/keyboard/store/overlays.dart";
import "package:desk/status/store/status.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart" hide Tab;

class ClaudeCard extends StatelessWidget {
  const ClaudeCard({
    required this.project,
    required this.tab,
    this.bare = false,
    super.key,
  });

  final Project project;
  final Tab tab;

  /// Full screen with no frame, as on the phone: no rounded panel or ring.
  final bool bare;

  @override
  Widget build(BuildContext context) {
    final query = context.state(finding)[tab.id];
    final needsYou = tab.attention == Attention.ATTENTION_NEEDS_YOU;
    return AnimatedContainer(
      duration: Motion.hover.duration,
      curve: Motion.curve,
      decoration: BoxDecoration(
        color: bare ? Tone.ground.color : Tone.panel.color,
        borderRadius: BorderRadius.circular(bare ? 0 : 12),
      ),
      foregroundDecoration: bare
          ? null
          : BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: needsYou ? Tone.amberRing.color : Colors.transparent,
              ),
            ),
      child: ImageDrop(
        tab: tab.id,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClaudeHeader(project: project, entry: tab, tab: tab.id),
            _Tasks(tab: tab.id),
            if (query != null) _Find(tab: tab.id, query: query),
            Expanded(
              child: _Body(project: project, entry: tab, query: query),
            ),
            if (tab.kind == TabKind.TAB_KIND_CLAUDE)
              _Limits(project: project, tab: tab.id),
            ComposerBox(
              tab: tab.id,
              steers: tab.kind == TabKind.TAB_KIND_CLAUDE,
            ),
          ],
        ),
      ),
    );
  }
}

class _Tasks extends SteadyWatch {
  const _Tasks({required super.tab});

  @override
  Widget show(BuildContext context, ClaudeTabState? value) =>
      value == null || value.tasks.isEmpty
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 8),
          child: TaskList(tasks: value.tasks),
        );
}

class _Find extends TabWatch<IList<Item>?> {
  const _Find({required super.tab, required this.query});

  final String query;

  @override
  IList<Item>? pick(IMap<String, Transcript> value) => switch (value[tab]) {
    final Loaded loaded => loaded.items,
    _ => null,
  };

  @override
  Widget show(BuildContext context, IList<Item>? value) => FindBar(
    tab: tab,
    count: value != null && query.isNotEmpty
        ? "${value.matching(query).length} found"
        : "",
  );
}

class _Body extends TabWatch<(String, String, bool, bool)> {
  _Body({required this.project, required this.entry, required this.query})
    : super(tab: entry.id);

  final Project project;
  final Tab entry;
  final String? query;

  @override
  (String, String, bool, bool) pick(IMap<String, Transcript> value) {
    final transcript = value[tab];
    return (
      transcript?.known?.failure ?? "",
      transcript?.known?.signIn ?? "",
      transcript is Loaded,
      transcript is Unloaded && transcript.failed,
    );
  }

  @override
  Widget show(BuildContext context, (String, String, bool, bool) value) =>
      switch (value) {
        (final failure, final signIn, _, _) when failure.isNotEmpty =>
          entry.kind == TabKind.TAB_KIND_AGENT
              ? Refused(
                  project: project,
                  reason: failure,
                  signIn: signIn.isNotEmpty,
                  agent: entry.agentName,
                  signInCommand: signIn,
                )
              : Refused(project: project, reason: failure, signIn: true),
        (_, _, true, _) => TranscriptList(tab: tab, query: query),
        (_, _, _, final failed) => LoadingNote(failed: failed),
      };
}

class _Limits extends SteadyWatch {
  const _Limits({required this.project, required super.tab});

  final Project project;

  @override
  Widget show(BuildContext context, ClaudeTabState? value) {
    final snapshot = context.state(status);
    final stopped = snapshot.usage.sendsStoppedUntil.time;
    final signedOut = snapshot.hasSignIn() && !snapshot.signIn.admitted;
    if ((value?.failure ?? "").isNotEmpty) {
      return const SizedBox.shrink();
    }
    if (signedOut) {
      return Refused(
        project: project,
        reason: snapshot.signIn.reason.isEmpty
            ? "Not signed in with a Claude subscription"
            : snapshot.signIn.reason,
        signIn: true,
      );
    }
    if (stopped != null && stopped.isAfter(DateTime.now())) {
      return Refused(
        project: project,
        reason: "Limit reached, resets ${stopped.weekdayTime}",
        signIn: false,
      );
    }
    return const SizedBox.shrink();
  }
}
