import "dart:async";

import "package:desk/app/menu_entry.dart";
import "package:desk/keyboard/model/aim.dart";
import "package:desk/keyboard/model/command.dart";
import "package:desk/keyboard/store/commands.dart";
import "package:desk/keyboard/widget/keystroke.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

class CommandEntry extends StatelessWidget {
  const CommandEntry({required this.command, required this.aim, super.key});

  final Command command;
  final Aim aim;

  @override
  Widget build(BuildContext context) {
    final scope = Caffeine.of(context);
    return MenuEntry(
      onPressed: () => unawaited(scope.fire(aimed, (command, aim))),
      trailing: Keystroke(command),
      child: Text(command.label),
    );
  }
}
