import "dart:async";

import "package:desk/app/ring.dart";
import "package:desk/app/tone.dart";
import "package:desk/keyboard/model/command.dart";
import "package:desk/keyboard/model/hint.dart";
import "package:desk/keyboard/store/overlays.dart";
import "package:desk/keyboard/widget/keystroke.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter/services.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

/// Every shortcut desk has, in one place.
class ShortcutSheet extends StatelessWidget {
  const ShortcutSheet({super.key});

  /// The commands by where they act, and the keys that are not commands.
  static const _groups = <(String, List<Hint>)>[
    (
      "Projects",
      [
        Hint.command(Command.addProject),
        Hint.command(Command.previousProject),
        Hint.command(Command.nextProject),
        Hint.key("Project 1 to 9", "⌃1 – ⌃9"),
      ],
    ),
    (
      "Tabs",
      [
        Hint.command(Command.newClaude),
        Hint.command(Command.newShell),
        Hint.command(Command.claudeRight),
        Hint.command(Command.claudeBelow),
        Hint.command(Command.shellRight),
        Hint.command(Command.shellBelow),
        Hint.command(Command.previousTab),
        Hint.command(Command.nextTab),
        Hint.key("Tab 1 to 9", "⌘1 – ⌘9"),
        Hint.command(Command.zoomTab),
        Hint.command(Command.hideTab),
        Hint.command(Command.closeTab),
        Hint.command(Command.find),
      ],
    ),
    (
      "Moving around",
      [
        Hint.command(Command.focusNext),
        Hint.command(Command.focusPrevious),
        Hint.command(Command.focusLeft),
        Hint.command(Command.focusRight),
        Hint.command(Command.focusUp),
        Hint.command(Command.focusDown),
        Hint.command(Command.nextNeedingYou),
        Hint.command(Command.palette),
        Hint.command(Command.sidebar),
        Hint.command(Command.theme),
        Hint.command(Command.shortcuts),
      ],
    ),
    (
      "Input box",
      [
        Hint.key("Send, or queue during a turn", "↩"),
        Hint.key("Steer into the turn", "⌥↩"),
        Hint.key("New line", "⇧↩"),
        Hint.key("Interrupt", "Esc"),
        Hint.key("Take the suggestion", "⇥"),
        Hint.key("Earlier prompts", "↑"),
        Hint.key("Paste inline", "⌘⇧V"),
      ],
    ),
  ];

  /// Every command, so a new one cannot be left out of the sheet.
  static Set<Command> get listed => {
    for (final (_, hints) in _groups)
      for (final hint in hints)
        if (hint case CommandHint(:final command)) command,
  };

  @override
  Widget build(BuildContext context) {
    if (!context.state(shortcutsOpen)) {
      return const SizedBox.shrink();
    }
    void close() => unawaited(context.fire(shortcutsToggled, false));
    return Positioned.fill(
      child: CallbackShortcuts(
        bindings: {const SingleActivator(LogicalKeyboardKey.escape): close},
        child: Focus(
          autofocus: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: close,
            child: ColoredBox(
              color: Tone.ground.color.withValues(alpha: 0.5),
              child: Center(
                child: GestureDetector(
                  onTap: () {},
                  child: Container(
                    width: 760,
                    padding: const EdgeInsets.fromLTRB(22, 18, 22, 20),
                    decoration: BoxDecoration(
                      color: Tone.sheet.color,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: Tone.edge.color.ring(),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 28,
                      children: [
                        for (final column in [_groups.take(2), _groups.skip(2)])
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: 16,
                              children: [
                                for (final (title, hints) in column)
                                  _Group(
                                    title: title,
                                    rows: IList(hints).lines,
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.title, required this.rows});

  final String title;
  final IList<(String, String)> rows;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 7,
    children: [
      Text(
        title,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: Tone.quiet.color,
        ),
      ),
      for (final (label, keys) in rows)
        Row(
          spacing: 12,
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(fontSize: 13, color: Tone.text.color),
              ),
            ),
            Text(keys, style: Keystroke.style(11.5)),
          ],
        ),
    ],
  );
}
