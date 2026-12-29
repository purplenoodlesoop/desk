import "package:caffeine/caffeine.dart";
import "package:desk/app/motion.dart";
import "package:desk/app/tone.dart";
import "package:desk/app/watch.dart";
import "package:desk/claude/model/at_work.dart";
import "package:desk/claude/model/transcript.dart";
import "package:desk/claude/store/transcripts.dart";
import "package:desk/claude/widget/tab_watch.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:material_ui/material_ui.dart" hide Tab;

/// How much runs in all these projects' tabs: main sessions, subagents,
/// shells and the rest, as the numbers beside the tabs add up.
class RunningIn extends Watch<IMap<String, Transcript>, int> {
  const RunningIn({required this.projects, super.key});

  final Iterable<Project> projects;

  @override
  Store<IMap<String, Transcript>> get store => transcripts;

  @override
  int pick(IMap<String, Transcript> value) =>
      projects.fold(0, (sum, project) => sum + value.running(project));

  @override
  Widget show(BuildContext context, int value) =>
      _Running(count: value, word: " running");
}

/// How much runs in a tab, its main session among it: its part of the number
/// on its project's row. What it is made of is told on hover.
class RunningInTab extends TabWatch<AtWork> {
  RunningInTab({required this.entry, super.key}) : super(tab: entry.id);

  final Tab entry;

  @override
  AtWork pick(IMap<String, Transcript> value) => value.atWork(entry);

  @override
  Widget show(BuildContext context, AtWork value) => Tooltip(
    message: value.words,
    child: _Running(count: value.count),
  );
}

class _Running extends StatelessWidget {
  const _Running({required this.count, this.word = ""});

  final int count;
  final String word;

  @override
  Widget build(BuildContext context) => AnimatedSize(
    duration: Motion.count.duration,
    curve: Motion.curve,
    child: count == 0
        ? const SizedBox.shrink()
        : Text(
            "$count$word",
            maxLines: 1,
            style: TextStyle(
              fontSize: 11,
              color: Tone.accent.color,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
  );
}
