import "dart:async";

import "package:desk/keyboard/model/command.dart";
import "package:desk/keyboard/store/commands.dart";
import "package:desk/machine/widget/machine_set.dart";
import "package:flutter/services.dart";
import "package:material_ui/material_ui.dart";

class Keys extends StatelessWidget {
  const Keys({required this.child, super.key});

  final Widget child;

  static const List<LogicalKeyboardKey> _digits = [
    LogicalKeyboardKey.digit1,
    LogicalKeyboardKey.digit2,
    LogicalKeyboardKey.digit3,
    LogicalKeyboardKey.digit4,
    LogicalKeyboardKey.digit5,
    LogicalKeyboardKey.digit6,
    LogicalKeyboardKey.digit7,
    LogicalKeyboardKey.digit8,
    LogicalKeyboardKey.digit9,
  ];

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {
      const SingleActivator(LogicalKeyboardKey.escape): () =>
          unawaited(context.fireOnActive(escaped, null)),
      for (final command in Command.values)
        command.activator: () => unawaited(
          context.fireOnActive(commanded, command, command: command),
        ),
      for (final (index, digit) in _digits.indexed) ...{
        SingleActivator(digit, control: true): () =>
            unawaited(context.fireOnActive(projectAt, index)),
        SingleActivator(digit, meta: true): () =>
            unawaited(context.fireOnActive(tabAt, index)),
      },
    },
    child: Actions(
      actions: {
        CommandIntent: CallbackAction<CommandIntent>(
          onInvoke: (intent) {
            unawaited(
              context.fireOnActive(
                commanded,
                intent.command,
                command: intent.command,
              ),
            );
            return null;
          },
        ),
      },
      child: Focus(autofocus: true, child: child),
    ),
  );
}
