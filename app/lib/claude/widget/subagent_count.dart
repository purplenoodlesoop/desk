import "package:desk/app/motion.dart";
import "package:desk/app/tone.dart";
import "package:desk/claude/model/runs.dart";
import "package:desk/claude/model/transcript.dart";
import "package:desk/claude/widget/tab_watch.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:material_ui/material_ui.dart";

class SubagentCount extends TabWatch<int> {
  const SubagentCount({required super.tab, super.key});

  @override
  int pick(IMap<String, Transcript> value) =>
      value[tab]?.known?.runs
          .where((run) => run.live && run.kind == RunKind.RUN_KIND_AGENT)
          .length ??
      0;

  @override
  Widget show(BuildContext context, int value) => AnimatedSize(
    duration: Motion.count.duration,
    curve: Motion.curve,
    child: AnimatedSwitcher(
      duration: Motion.count.duration,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(scale: animation, child: child),
      ),
      child: value > 0
          ? Padding(
              key: ValueKey(value),
              padding: const EdgeInsets.only(left: 4),
              child: Text(
                "$value",
                style: TextStyle(fontSize: 10.5, color: Tone.muted.color),
              ),
            )
          : const SizedBox.shrink(key: ValueKey(0)),
    ),
  );
}
