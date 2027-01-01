import "package:desk/app/family.dart";
import "package:desk/app/motion.dart";
import "package:desk/app/tone.dart";
import "package:desk/claude/model/pulse.dart";
import "package:desk/claude/model/transcript.dart";
import "package:desk/claude/widget/agent_activity.dart";
import "package:desk/claude/widget/runs_panel.dart";
import "package:desk/claude/widget/shimmer.dart";
import "package:desk/claude/widget/spinner.dart";
import "package:desk/claude/widget/tab_watch.dart";
import "package:desk/claude/widget/ticking.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:material_ui/material_ui.dart";

class StatusLine extends StatelessWidget {
  const StatusLine({required this.tab, super.key});

  final String tab;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _PulseLine(tab: tab),
      RunsPanel(tab: tab),
      AgentActivityPanel(tab: tab),
    ],
  );
}

/// Fades as an [AnimatedSwitcher] does by itself, but for the key: that takes
/// the child's own, so that two of a kind stand in it with one key when the
/// line changes there and back while it still fades.
Widget _fade(Widget child, Animation<double> animation) =>
    FadeTransition(opacity: animation, child: child);

class _PulseLine extends TabWatch<Pulse> {
  const _PulseLine({required super.tab});

  @override
  Pulse pick(IMap<String, Transcript> value) =>
      value[tab]?.known?.pulse ?? const Pulse.quiet();

  @override
  Widget show(BuildContext context, Pulse value) => AnimatedSize(
    duration: Motion.fold.duration,
    curve: Motion.curve,
    alignment: Alignment.bottomLeft,
    child: AnimatedSwitcher(
      duration: Motion.fold.duration,
      transitionBuilder: _fade,
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.topLeft,
        children: [...previous, ?current],
      ),
      child: switch (value) {
        Quiet() => const SizedBox(
          key: ValueKey("quiet"),
          width: double.infinity,
        ),
        Waiting() => const _Waiting(key: ValueKey("waiting")),
        Running(:final liveness) => _Running(
          key: const ValueKey("running"),
          liveness: liveness,
        ),
      },
    ),
  );
}

class _Waiting extends StatelessWidget {
  const _Waiting({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(6, 2, 6, 8),
    child: Text(
      "●  Waiting for you",
      style: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w500,
        color: Tone.amber.color,
      ),
    ),
  );
}

class _Running extends StatelessWidget {
  const _Running({required this.liveness, super.key});

  final Liveness liveness;

  @override
  Widget build(BuildContext context) {
    final thought = liveness.thought.trim();
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 2, 6, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 3,
        children: [
          Row(
            spacing: 8,
            children: [
              Spinner(
                color: liveness.phase == Phase.PHASE_RETRYING
                    ? Tone.amber.color
                    : Tone.accent.color,
              ),
              Shimmer(
                base: Tone.soft.color,
                highlight: Tone.bright.color,
                child: Text(
                  liveness.verb,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Expanded(child: _Tail(liveness: liveness)),
            ],
          ),
          if (thought.isNotEmpty) _Thought(thought: thought),
        ],
      ),
    );
  }
}

class _Tail extends StatelessWidget {
  const _Tail({required this.liveness});

  final Liveness liveness;

  @override
  Widget build(BuildContext context) => Ticking(
    builder: (context, now) {
      final detail = liveness.detail(now).replaceAll("\n", " ");
      return Text.rich(
        TextSpan(
          children: [
            if (detail.isNotEmpty)
              TextSpan(
                text: detail.length > 64
                    ? "${detail.substring(0, 63)}… "
                    : "$detail ",
                style: TextStyle(
                  fontFamily: liveness.phase == Phase.PHASE_TOOL
                      ? Family.mono.name
                      : null,
                  fontSize: 11.5,
                  color: Tone.quiet.color,
                ),
              ),
            TextSpan(text: "(${liveness.meta(now)})"),
          ],
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 12, color: Tone.quiet.color),
      );
    },
  );
}

class _Thought extends StatelessWidget {
  const _Thought({required this.thought});

  final String thought;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 21),
    child: AnimatedSwitcher(
      duration: const Duration(milliseconds: 260),
      transitionBuilder: _fade,
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.centerLeft,
        children: [...previous, ?current],
      ),
      child: Text(
        thought.replaceAll("\n", " "),
        key: ValueKey(thought),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12,
          fontStyle: FontStyle.italic,
          color: Tone.quiet.color,
        ),
      ),
    ),
  );
}
