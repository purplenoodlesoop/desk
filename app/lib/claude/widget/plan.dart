import "dart:async";

import "package:desk/claude/model/composer.dart";
import "package:desk/claude/store/actions.dart";
import "package:desk/claude/store/composers.dart";
import "package:desk/claude/widget/items.dart";
import "package:desk/claude/widget/requests.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

class PlanView extends StatelessWidget {
  const PlanView({required this.tab, required this.request, super.key});

  final String tab;
  final PlanRequest request;

  void _keepPlanning(BuildContext context) {
    final composer = context.state(composers, listen: false)[tab];
    final feedback = composer?.field.text ?? "";
    unawaited(
      context.fire(
        answered,
        AnswerRequest(
          tabId: tab,
          requestId: request.requestId,
          deny: Deny(message: feedback),
        ),
      ),
    );
    if (composer != null) {
      unawaited(
        context.fire(composerChanged, (tab, (Composer c) => c.cleared)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (request.answered) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          NoteLine(text: request.approved ? "Plan approved" : "Kept planning"),
          Prose(text: request.plan),
        ],
      );
    }
    return AmberBox(
      title: "PLAN",
      children: [
        Prose(text: request.plan),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Row(
            spacing: 8,
            children: [
              Choice(
                label: "Approve",
                primary: true,
                onTap: () => unawaited(
                  context.fire(
                    answered,
                    AnswerRequest(
                      tabId: tab,
                      requestId: request.requestId,
                      allow: Allow(),
                    ),
                  ),
                ),
              ),
              Choice(
                label: "Keep planning",
                primary: false,
                onTap: () => _keepPlanning(context),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
