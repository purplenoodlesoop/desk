import "dart:async";

import "package:desk/app/family.dart";
import "package:desk/app/press.dart";
import "package:desk/app/tone.dart";
import "package:desk/gen/desk/v1/tabs.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/workspace/store/tab_actions.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

class Refused extends StatelessWidget {
  const Refused({
    required this.project,
    required this.reason,
    required this.signIn,
    this.agent = "",
    this.signInCommand = "claude auth login",
    super.key,
  });

  final Project project;
  final String reason;
  final bool signIn;
  final String agent;
  final String signInCommand;

  @override
  Widget build(BuildContext context) {
    final lines = reason.trim().split("\n");
    final detail = lines.skip(1).join("\n").trim();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Text(
            lines.first,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
          if (signIn && agent.isEmpty)
            Text(
              "desk runs Claude only on your Claude subscription, "
              "so nothing was sent.",
              style: TextStyle(
                fontSize: 13.5,
                height: 1.55,
                color: Tone.prose.color,
              ),
            ),
          if (detail.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                border: Border(
                  left: BorderSide(color: Tone.red.color, width: 2),
                ),
              ),
              child: Text(
                detail,
                style: TextStyle(
                  fontFamily: Family.mono.name,
                  fontSize: 12,
                  color: Tone.muted.color,
                ),
              ),
            ),
          if (signIn) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: Press(
                decoration: BoxDecoration(
                  color: Tone.chip.color,
                  borderRadius: BorderRadius.circular(7),
                ),
                foreground: BoxDecoration(
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(color: Tone.accent.color),
                ),
                onTap: () => unawaited(
                  context.fire(
                    tabOpened,
                    OpenRequest(
                      projectId: project.id,
                      newShell: NewShell(command: signInCommand),
                      placement: Placement(alone: Alone()),
                    ),
                  ),
                ),
                child: Container(
                  height: 34,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.center,
                  child: Text(
                    agent.isEmpty ? "Sign in with claude.ai" : "Sign in",
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
            Text(
              "Opens a shell tab running $signInCommand.",
              style: TextStyle(fontSize: 12, color: Tone.quiet.color),
            ),
          ],
        ],
      ),
    );
  }
}
