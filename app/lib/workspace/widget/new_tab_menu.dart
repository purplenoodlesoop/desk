import "dart:async";

import "package:desk/app/glyph.dart";
import "package:desk/app/menu_button.dart";
import "package:desk/app/menu_entry.dart";
import "package:desk/gen/desk/v1/layout.pb.dart";
import "package:desk/keyboard/model/aim.dart";
import "package:desk/keyboard/model/command.dart";
import "package:desk/keyboard/store/commands.dart";
import "package:desk/keyboard/widget/command_entry.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

class NewTabMenu extends StatelessWidget {
  const NewTabMenu({required this.aim, this.alone = false, super.key});

  final Aim aim;
  final bool alone;

  bool get _inPane => aim is AtTab;

  static const _beside = [
    Command.claudeRight,
    Command.claudeBelow,
    Command.shellRight,
    Command.shellBelow,
  ];

  @override
  Widget build(BuildContext context) {
    final agents = context
        .state(workspace)
        .agents
        .where((agent) => agent.available);
    return MenuButton(
      glyph: Glyph.add,
      alignEnd: _inPane,
      entries: [
        if (alone) ...[
          CommandEntry(command: Command.newClaude, aim: aim),
          CommandEntry(command: Command.newShell, aim: aim),
          const MenuRule(),
        ],
        for (final command in _beside) CommandEntry(command: command, aim: aim),
        if (agents.isNotEmpty) const MenuRule(),
        for (final agent in agents)
          for (final (edge, side) in const [
            (Edge.EDGE_RIGHT, "right"),
            (Edge.EDGE_BELOW, "below"),
          ])
            MenuEntry(
              onPressed: () =>
                  unawaited(context.fire(agentOpened, (agent.id, edge, aim))),
              child: Text("${agent.name} $side"),
            ),
      ],
    );
  }
}
