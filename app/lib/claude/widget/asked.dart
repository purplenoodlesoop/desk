import "dart:async";

import "package:desk/app/glyph.dart";
import "package:desk/app/press.dart";
import "package:desk/app/ring.dart";
import "package:desk/app/tone.dart";
import "package:desk/claude/store/actions.dart";
import "package:desk/claude/store/picks.dart";
import "package:desk/claude/widget/requests.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

class Asked extends StatelessWidget {
  const Asked({required this.tab, required this.request, super.key});

  final String tab;
  final QuestionRequest request;

  /// One question with one answer goes out as soon as an option is clicked.
  bool get _instant =>
      request.questions.length == 1 && !request.questions.first.multiSelect;

  void _send(BuildContext context, Map<String, String> answers) => unawaited(
    context.fire(
      answered,
      AnswerRequest(
        tabId: tab,
        requestId: request.requestId,
        answers: Answers(answers: answers.entries),
      ),
    ),
  );

  Map<String, String> _from(IMap<String, Chosen> chosen) => {
    for (final question in request.questions)
      question.question: (chosen[question.question] ?? _nothing).answer,
  };

  static const Chosen _nothing = (options: ISetConst({}), other: null);

  @override
  Widget build(BuildContext context) {
    final chosen =
        context.state(picks)[request.requestId] ?? const IMapConst({});
    final complete = request.questions.every(
      (q) => (chosen[q.question] ?? _nothing).answer.isNotEmpty,
    );
    void sendIfComplete() {
      final now =
          context.state(picks, listen: false)[request.requestId] ??
          const IMapConst({});
      if (request.questions.every(
        (q) => (now[q.question] ?? _nothing).answer.isNotEmpty,
      )) {
        _send(context, _from(now));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        for (final question in request.questions) ...[
          Text.rich(
            TextSpan(
              text: question.question,
              children: [
                TextSpan(
                  text: question.multiSelect ? "  Pick any" : "  Pick one",
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: Tone.quiet.color,
                  ),
                ),
              ],
            ),
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
          for (final option in question.options)
            _Option(
              label: option.label,
              description: option.description,
              several: question.multiSelect,
              chosen:
                  (chosen[question.question]?.options.contains(option.label) ??
                      false) &&
                  !_instant,
              onTap: () {
                if (_instant) {
                  _send(context, {question.question: option.label});
                } else {
                  unawaited(
                    context.fire(picked, (
                      request.requestId,
                      question.question,
                      option.label,
                      question.multiSelect,
                    )),
                  );
                }
              },
            ),
          _Option(
            label: "Other…",
            description: "",
            several: question.multiSelect,
            chosen: chosen[question.question]?.other != null,
            onTap: () => unawaited(
              context.fire(otherPicked, (
                request.requestId,
                question.question,
                question.multiSelect,
              )),
            ),
          ),
          if (chosen[question.question]?.other != null)
            _OwnAnswer(
              onChanged: (text) => unawaited(
                context.fire(otherTyped, (
                  request.requestId,
                  question.question,
                  text,
                )),
              ),
              onSubmitted: sendIfComplete,
            ),
        ],
        if (complete && !_instant ||
            _instant && chosen.values.any((c) => c.answer.isNotEmpty))
          Align(
            alignment: Alignment.centerLeft,
            child: Choice(label: "Send", primary: true, onTap: sendIfComplete),
          ),
      ],
    );
  }
}

/// A question's own answer, typed in place of or beside its options.
class _OwnAnswer extends StatelessWidget {
  const _OwnAnswer({required this.onChanged, required this.onSubmitted});

  final ValueChanged<String> onChanged;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    decoration: BoxDecoration(
      color: Tone.field.color,
      borderRadius: BorderRadius.circular(7),
    ),
    child: TextField(
      autofocus: true,
      style: const TextStyle(fontSize: 13),
      cursorColor: Tone.accent.color,
      decoration: InputDecoration.collapsed(
        hintText: "Your answer",
        hintStyle: TextStyle(color: Tone.quiet.color),
      ),
      onChanged: onChanged,
      onSubmitted: (_) => onSubmitted(),
    ),
  );
}

class _Option extends StatelessWidget {
  const _Option({
    required this.label,
    required this.description,
    required this.several,
    required this.chosen,
    required this.onTap,
  });

  final String label;
  final String description;

  /// Whether more than one can be picked: a square to tick, not a circle.
  final bool several;
  final bool chosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Press(
    onTap: onTap,
    decoration: BoxDecoration(
      color: Tone.chip.color,
      borderRadius: BorderRadius.circular(7),
    ),
    foreground: chosen
        ? Tone.accent.color.inset(7)
        : Colors.transparent.inset(7),
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 9,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: _Mark(several: several, chosen: chosen),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Tone.bright.color,
                  ),
                ),
                if (description.isNotEmpty)
                  Text(
                    description,
                    style: TextStyle(fontSize: 12, color: Tone.muted.color),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// A circle for one of several options, a square where any number can be
/// picked; filled once picked.
class _Mark extends StatelessWidget {
  const _Mark({required this.several, required this.chosen});

  final bool several;
  final bool chosen;

  @override
  Widget build(BuildContext context) => Container(
    width: 14,
    height: 14,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: chosen ? Tone.accent.color : null,
      borderRadius: BorderRadius.circular(several ? 4 : 7),
      border: Border.all(
        color: chosen ? Tone.accent.color : Tone.faint.color,
        width: 1.2,
      ),
    ),
    child: switch ((several, chosen)) {
      (_, false) => null,
      (true, true) => GlyphIcon(Glyph.check, color: Tone.card.color),
      (false, true) => Container(
        width: 5,
        height: 5,
        decoration: BoxDecoration(
          color: Tone.card.color,
          shape: BoxShape.circle,
        ),
      ),
    },
  );
}
