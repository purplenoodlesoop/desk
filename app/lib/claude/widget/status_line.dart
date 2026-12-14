import "dart:async";

import "package:desk/app/family.dart";
import "package:desk/app/motion.dart";
import "package:desk/app/tone.dart";
import "package:desk/claude/model/pulse.dart";
import "package:desk/claude/model/transcript.dart";
import "package:desk/claude/widget/shimmer.dart";
import "package:desk/claude/widget/spinner.dart";
import "package:desk/claude/widget/tab_watch.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:material_ui/material_ui.dart";

class StatusLine extends TabWatch<Pulse> {
  const StatusLine({required super.tab, super.key});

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
        final Running running => _Running(
          key: const ValueKey("running"),
          pulse: running,
        ),
        final Busy busy => _Busy(key: const ValueKey("busy"), pulse: busy),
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

class _Busy extends StatelessWidget {
  const _Busy({required this.pulse, super.key});

  final Busy pulse;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(6, 2, 6, 8),
    child: Row(
      spacing: 8,
      children: [
        Spinner(color: Tone.muted.color),
        Expanded(
          child: Text(
            pulse.words,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12.5, color: Tone.muted.color),
          ),
        ),
      ],
    ),
  );
}

class _Running extends StatelessWidget {
  const _Running({required this.pulse, super.key});

  final Running pulse;

  @override
  Widget build(BuildContext context) {
    final thought = pulse.liveness.thought.trim();
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 2, 6, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 3,
        children: [
          Row(
            spacing: 8,
            children: [
              Spinner(color: Tone.accent.color),
              Shimmer(
                base: Tone.soft.color,
                highlight: Tone.bright.color,
                child: Text(
                  pulse.verb,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Expanded(child: _Tail(pulse: pulse)),
            ],
          ),
          if (thought.isNotEmpty) _Thought(thought: thought),
        ],
      ),
    );
  }
}

class _Tail extends StatefulWidget {
  const _Tail({required this.pulse});

  final Running pulse;

  @override
  State<_Tail> createState() => _TailState();
}

class _TailState extends State<_Tail> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final detail = widget.pulse.detail.replaceAll("\n", " ");
    return Text.rich(
      TextSpan(
        children: [
          if (detail.isNotEmpty)
            TextSpan(
              text: detail.length > 64
                  ? "${detail.substring(0, 63)}… "
                  : "$detail ",
              style: TextStyle(
                fontFamily: Family.mono.name,
                fontSize: 11.5,
                color: Tone.quiet.color,
              ),
            ),
          TextSpan(text: "(${widget.pulse.meta(DateTime.now())})"),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(fontSize: 12, color: Tone.quiet.color),
    );
  }
}

class _Thought extends StatelessWidget {
  const _Thought({required this.thought});

  final String thought;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 21),
    child: AnimatedSwitcher(
      duration: const Duration(milliseconds: 260),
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
