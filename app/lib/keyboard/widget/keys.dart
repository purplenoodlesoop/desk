import "dart:async";

import "package:desk/keyboard/model/command.dart";
import "package:desk/keyboard/store/commands.dart";
import "package:flutter/services.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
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
          unawaited(context.fire(escaped, null)),
      for (final command in Command.values)
        command.activator: () => unawaited(context.fire(commanded, command)),
      for (final (index, digit) in _digits.indexed) ...{
        SingleActivator(digit, control: true): () =>
            unawaited(context.fire(projectAt, index)),
        SingleActivator(digit, meta: true): () =>
            unawaited(context.fire(tabAt, index)),
      },
    },
    child: Actions(
      actions: {
        CommandIntent: CallbackAction<CommandIntent>(
          onInvoke: (intent) {
            unawaited(context.fire(commanded, intent.command));
            return null;
          },
        ),
      },
      child: Focus(autofocus: true, child: child),
    ),
  );
}
