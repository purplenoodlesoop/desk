import "dart:async";

import "package:auto_route/auto_route.dart";
import "package:desk/app/tone.dart";
import "package:desk/claude/widget/refused.dart";
import "package:desk/status/store/status.dart";
import "package:desk/workspace/model/shown.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:flutter/services.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

@RoutePage()
class SignInScreen extends StatelessWidget {
  const SignInScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final signIn = context.state(status).signIn;
    final snapshot = context.state(workspace);
    final project = snapshot.projects
        .where((p) => p.id == snapshot.focusedProject?.id)
        .followedBy(snapshot.projects)
        .firstOrNull;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            unawaited(context.router.maybePop()),
      },
      child: Focus(
        autofocus: true,
        child: ColoredBox(
          color: Tone.ground.color,
          child: Center(
            child: Container(
              width: 520,
              decoration: BoxDecoration(
                color: Tone.sheet.color,
                borderRadius: BorderRadius.circular(12),
              ),
              child: project == null
                  ? const SizedBox.shrink()
                  : GestureDetector(
                      onTap: () => unawaited(context.router.maybePop()),
                      child: Refused(
                        project: project,
                        reason: signIn.reason.isEmpty
                            ? "Sign in to Claude Code again"
                            : signIn.reason,
                        signIn: true,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
