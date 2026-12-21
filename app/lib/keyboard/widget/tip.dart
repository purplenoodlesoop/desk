import "package:desk/app/tone.dart";
import "package:desk/keyboard/model/command.dart";
import "package:desk/keyboard/model/hint.dart";
import "package:desk/keyboard/model/key_hints.dart";
import "package:desk/keyboard/widget/keystroke.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:material_ui/material_ui.dart";

class Tip extends StatelessWidget {
  const Tip({required this.hints, required this.child, super.key});

  Tip.of(Command command, {required this.child, super.key})
    : hints = IList([Hint.command(command)]);

  final IList<Hint> hints;
  final Widget child;

  IList<Command> get commands =>
      hints.whereType<CommandHint>().map((hint) => hint.command).toIList();

  @override
  Widget build(BuildContext context) => Tooltip(
    richMessage: TextSpan(
      children: [
        for (final (index, (label, keys)) in hints.lines.indexed) ...[
          if (index > 0)
            TextSpan(
              text: "  ·  ",
              style: TextStyle(color: Tone.faint.color),
            ),
          TextSpan(text: label),
          if (KeyHints.shown && keys.isNotEmpty)
            TextSpan(text: "  $keys", style: Keystroke.style(12)),
        ],
      ],
    ),
    child: child,
  );
}
