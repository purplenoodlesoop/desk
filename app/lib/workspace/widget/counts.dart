import "package:desk/app/motion.dart";
import "package:desk/app/tone.dart";
import "package:desk/claude/widget/spinner.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/workspace/widget/marks.dart";
import "package:material_ui/material_ui.dart";

class ProjectCounts extends StatelessWidget {
  const ProjectCounts({required this.project, super.key});

  final Project project;

  @override
  Widget build(BuildContext context) {
    final quiet = project.working == 0 && project.waiting == 0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Appearing(
          shown: project.working > 0,
          child: _Count(
            mark: Spinner(color: Tone.accent.color, size: 12),
            count: project.working,
            color: Tone.accent.color,
          ),
        ),
        _Appearing(
          shown: project.waiting > 0,
          child: _Count(
            mark: Text(
              "●",
              style: TextStyle(fontSize: 9, height: 1, color: Tone.amber.color),
            ),
            count: project.waiting,
            color: Tone.amber.color,
          ),
        ),
        _Appearing(
          shown: quiet && project.attention == Attention.ATTENTION_UNSEEN,
          child: const Padding(
            padding: EdgeInsets.only(left: 8),
            child: AttentionDot(attention: Attention.ATTENTION_UNSEEN),
          ),
        ),
        _Appearing(
          shown: quiet && project.attention == Attention.ATTENTION_NEEDS_YOU,
          child: const Padding(
            padding: EdgeInsets.only(left: 8),
            child: AttentionDot(attention: Attention.ATTENTION_NEEDS_YOU),
          ),
        ),
      ],
    );
  }
}

class _Appearing extends StatelessWidget {
  const _Appearing({required this.shown, required this.child});

  final bool shown;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedSize(
    duration: Motion.count.duration,
    curve: Motion.curve,
    child: AnimatedSwitcher(
      duration: Motion.count.duration,
      switchInCurve: Motion.curve,
      switchOutCurve: Motion.curve,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(scale: animation, child: child),
      ),
      child: shown ? child : const SizedBox.shrink(),
    ),
  );
}

class _Count extends StatelessWidget {
  const _Count({required this.mark, required this.count, required this.color});

  final Widget mark;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 8),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        mark,
        Text(
          "$count",
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    ),
  );
}
