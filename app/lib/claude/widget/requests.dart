import "dart:async";

import "package:desk/app/family.dart";
import "package:desk/app/press.dart";
import "package:desk/app/tone.dart";
import "package:desk/claude/store/actions.dart";
import "package:desk/claude/widget/asked.dart";
import "package:desk/claude/widget/items.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

class AmberBox extends StatelessWidget {
  const AmberBox({
    required this.title,
    required this.children,
    this.fill,
    super.key,
  });

  final String title;
  final List<Widget> children;
  final Color? fill;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: fill ?? Tone.box.color,
      borderRadius: BorderRadius.circular(9),
    ),
    foregroundDecoration: BoxDecoration(
      borderRadius: BorderRadius.circular(9),
      border: Border.all(color: Tone.amber.color),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.1,
            color: Tone.amber.color,
          ),
        ),
        ...children,
      ],
    ),
  );
}

class Choice extends StatelessWidget {
  const Choice({
    required this.label,
    required this.primary,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool primary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Press(
    onTap: onTap,
    decoration: BoxDecoration(
      color: primary ? Tone.amber.color : Tone.pill.color,
      borderRadius: BorderRadius.circular(7),
    ),
    hovered: primary
        ? BoxDecoration(
            color: const Color(0xFFFFC633),
            borderRadius: BorderRadius.circular(7),
          )
        : null,
    child: Container(
      height: 30,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      alignment: Alignment.center,
      child: Text(
        label,
        style: TextStyle(
          fontSize: 13,
          fontWeight: primary ? FontWeight.w600 : FontWeight.w400,
          color: primary ? Tone.ground.color : Tone.text.color,
        ),
      ),
    ),
  );
}

class PermissionView extends StatelessWidget {
  const PermissionView({required this.tab, required this.request, super.key});

  final String tab;
  final PermissionRequest request;

  void _answer(BuildContext context, {required bool allow}) => unawaited(
    context.fire(
      answered,
      allow
          ? AnswerRequest(
              tabId: tab,
              requestId: request.requestId,
              allow: Allow(),
            )
          : AnswerRequest(
              tabId: tab,
              requestId: request.requestId,
              deny: Deny(),
            ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (request.answered) {
      return NoteLine(
        text: [
          if (request.allowed) "Allowed" else "Denied",
          request.toolName,
          request.summary,
        ].join("  "),
      );
    }
    return AmberBox(
      title: request.toolName == "Bash"
          ? "RUN COMMAND?"
          : "USE ${request.toolName.toUpperCase()}?",
      children: [
        Text(
          request.summary.isEmpty ? request.inputJson : request.summary,
          style: TextStyle(
            fontFamily: Family.mono.name,
            fontSize: 12.5,
            color: Tone.bright.color,
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Row(
            spacing: 8,
            children: [
              Choice(
                label: "Allow",
                primary: true,
                onTap: () => _answer(context, allow: true),
              ),
              Choice(
                label: "Deny",
                primary: false,
                onTap: () => _answer(context, allow: false),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class QuestionView extends StatelessWidget {
  const QuestionView({required this.tab, required this.request, super.key});

  final String tab;
  final QuestionRequest request;

  @override
  Widget build(BuildContext context) {
    if (request.answered) {
      return NoteLine(
        text: request.answers.entries
            .map((answer) => "${answer.key} → ${answer.value}")
            .join("\n"),
      );
    }
    return AmberBox(
      title: "CLAUDE ASKS",
      fill: const Color(0xFF161616),
      children: [Asked(tab: tab, request: request)],
    );
  }
}
