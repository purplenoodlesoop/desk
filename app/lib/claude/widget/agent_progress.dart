import "package:desk/app/family.dart";
import "package:desk/app/tone.dart";
import "package:desk/claude/model/runs.dart";
import "package:desk/claude/model/transcript.dart";
import "package:desk/claude/widget/spinner.dart";
import "package:desk/claude/widget/tab_watch.dart";
import "package:desk/claude/widget/ticking.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:material_ui/material_ui.dart";

class AgentProgress extends TabWatch<Run?> {
  const AgentProgress({required super.tab, required this.call, super.key});

  final ToolCall call;

  @override
  Run? pick(IMap<String, Transcript> value) => value[tab]?.known?.runs
      .where((run) => run.toolUseId == call.toolUseId)
      .firstOrNull;

  @override
  Widget show(BuildContext context, Run? value) {
    final run = value;
    if (run != null && run.live) {
      return _Line(
        mark: Spinner(color: Tone.accent.color, size: 11),
        doing: run.doing,
        child: Ticking(builder: (context, now) => _Words(text: run.stats(now))),
      );
    }
    final usage = call.hasAgent() ? call.agent.words : "";
    if (run != null) {
      return _Line(
        doing: "",
        child: _Words(text: run.stats(DateTime.now())),
      );
    }
    if (call.done && usage.isNotEmpty) {
      return _Line(
        doing: "",
        child: _Words(text: "${call.isError ? "Failed" : "Done"} · $usage"),
      );
    }
    return const SizedBox.shrink();
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.doing, required this.child, this.mark});

  final String doing;
  final Widget child;
  final Widget? mark;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 22, top: 2),
    child: Row(
      spacing: 6,
      children: [
        Text(
          "└",
          style: TextStyle(
            fontFamily: Family.mono.name,
            fontSize: 12,
            color: Tone.faint.color,
          ),
        ),
        ?mark,
        if (doing.isNotEmpty)
          Flexible(
            child: Text(
              doing.replaceAll("\n", " "),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: Family.mono.name,
                fontSize: 11.5,
                color: Tone.muted.color,
              ),
            ),
          ),
        if (doing.isNotEmpty)
          Text("·", style: TextStyle(fontSize: 11.5, color: Tone.faint.color)),
        child,
      ],
    ),
  );
}

class _Words extends StatelessWidget {
  const _Words({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: TextStyle(fontSize: 11.5, color: Tone.quiet.color));
}
