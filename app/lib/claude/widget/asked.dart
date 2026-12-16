import "dart:async";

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

  Map<String, String> _from(IMap<String, ISet<String>> chosen) => {
    for (final question in request.questions)
      question.question: (chosen[question.question] ?? const ISetConst({}))
          .join(", "),
  };

  @override
  Widget build(BuildContext context) {
    final chosen =
        context.state(picks)[request.requestId] ?? const IMapConst({});
    final other = context.state(othersOpen).contains(request.requestId);
    final complete = request.questions.every(
      (q) => (chosen[q.question] ?? const ISetConst({})).isNotEmpty,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        for (final question in request.questions) ...[
          Text(
            question.question,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
          for (final option in question.options)
            _Option(
              option: option,
              chosen:
                  !_instant &&
                  (chosen[question.question]?.contains(option.label) ?? false),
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
        ],
        if (!_instant && complete)
          Align(
            alignment: Alignment.centerLeft,
            child: Choice(
              label: "Send",
              primary: true,
              onTap: () => _send(context, _from(chosen)),
            ),
          ),
        if (other)
          TextField(
            cursorOpacityAnimates: false,
            autofocus: true,
            style: const TextStyle(fontSize: 13),
            decoration: InputDecoration.collapsed(
              hintText: "Your answer",
              hintStyle: TextStyle(color: Tone.quiet.color),
            ),
            onSubmitted: (text) => _send(context, {
              ..._from(chosen),
              request.questions.first.question: text,
            }),
          )
        else
          Press(
            onTap: () =>
                unawaited(context.fire(otherOpened, request.requestId)),
            child: Text(
              "Other answer…",
              style: TextStyle(fontSize: 13, color: Tone.muted.color),
            ),
          ),
      ],
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.option,
    required this.chosen,
    required this.onTap,
  });

  final QuestionOption option;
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 2,
        children: [
          Text(
            option.label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: Tone.bright.color,
            ),
          ),
          if (option.description.isNotEmpty)
            Text(
              option.description,
              style: TextStyle(fontSize: 12, color: Tone.muted.color),
            ),
        ],
      ),
    ),
  );
}
