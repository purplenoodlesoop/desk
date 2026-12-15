import "dart:async";

import "package:desk/app/press.dart";
import "package:desk/app/ring.dart";
import "package:desk/app/tone.dart";
import "package:desk/app/when.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/gen/desk/v1/tabs.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/keyboard/model/aim.dart";
import "package:desk/keyboard/model/command.dart";
import "package:desk/keyboard/store/commands.dart";
import "package:desk/keyboard/store/overlays.dart";
import "package:desk/keyboard/widget/keystroke.dart";
import "package:desk/workspace/store/sessions.dart";
import "package:desk/workspace/store/tab_actions.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

class NewTabSheet extends StatelessWidget {
  const NewTabSheet({required this.project, super.key});

  final Project project;

  void _open(BuildContext context, OpenRequest request) {
    unawaited(context.fire(tabOpened, request));
    unawaited(context.fire(newTabClosed, null));
  }

  void _run(BuildContext context, Command command) {
    unawaited(context.fire(aimed, (command, Aim.project(project.id))));
    unawaited(context.fire(newTabClosed, null));
  }

  OpenRequest get _alone => OpenRequest(
    projectId: project.id,
    placement: Placement(alone: Alone()),
  );

  @override
  Widget build(BuildContext context) {
    final open = project.tabs.map((tab) => tab.sessionId).toSet();
    final agents = context
        .state(workspace)
        .agents
        .where((agent) => agent.available);
    final continuing =
        (context.state(sessions)[project.id] ??
                const IListConst<SessionSummary>([]))
            .where((session) => !open.contains(session.sessionId))
            .take(8);
    return Container(
      width: 420,
      decoration: BoxDecoration(
        color: Tone.sheet.color,
        borderRadius: BorderRadius.circular(12),
        boxShadow: Tone.edge.color.ring(),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(
            height: 34,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 14),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text("New tab", style: TextStyle(fontSize: 12.5)),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                for (final command in const [
                  Command.newClaude,
                  Command.newShell,
                ])
                  _Choice(
                    label: command.label,
                    command: command,
                    primary: command == Command.newClaude,
                    onTap: () => _run(context, command),
                  ),
                for (final agent in agents)
                  _Choice(
                    label: "New ${agent.name}",
                    primary: false,
                    onTap: () => _open(
                      context,
                      _alone..newAgent = NewAgent(agentId: agent.id),
                    ),
                  ),
                if (continuing.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      "CONTINUE IN THIS FOLDER",
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.9,
                        color: Tone.quiet.color,
                      ),
                    ),
                  ),
                for (final session in continuing)
                  _Session(
                    session: session,
                    onTap: () => _open(
                      context,
                      _alone
                        ..attachClaude = AttachClaude(
                          sessionId: session.sessionId,
                        ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.primary,
    required this.onTap,
    this.command,
  });

  final String label;
  final Command? command;
  final bool primary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Press(
    onTap: onTap,
    decoration: BoxDecoration(
      color: Tone.chip.color,
      borderRadius: BorderRadius.circular(7),
    ),
    foreground: primary ? Tone.accent.color.inset(7) : null,
    child: Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        spacing: 10,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: primary ? FontWeight.w500 : FontWeight.w400,
                color: Tone.bright.color,
              ),
            ),
          ),
          if (command case final command?) Keystroke(command),
        ],
      ),
    ),
  );
}

class _Session extends StatelessWidget {
  const _Session({required this.session, required this.onTap});

  final SessionSummary session;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final when = session.lastModified.time;
    return Press(
      onTap: onTap,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(7)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          spacing: 10,
          children: [
            Expanded(
              child: Text(
                session.title.isEmpty ? session.sessionId : session.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13),
              ),
            ),
            if (when != null)
              Text(
                when.since(DateTime.now()),
                style: TextStyle(fontSize: 12, color: Tone.quiet.color),
              ),
          ],
        ),
      ),
    );
  }
}
