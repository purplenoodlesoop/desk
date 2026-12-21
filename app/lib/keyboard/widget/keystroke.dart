import "package:desk/app/tone.dart";
import "package:desk/keyboard/model/command.dart";
import "package:desk/keyboard/model/key_hints.dart";
import "package:material_ui/material_ui.dart";

class Keystroke extends StatelessWidget {
  const Keystroke(this.command, {this.size = 11.5, super.key});

  final Command command;
  final double size;

  static TextStyle style(double size) => TextStyle(
    fontSize: size,
    fontWeight: FontWeight.w600,
    color: Tone.neon.color,
    shadows: [
      Shadow(color: Tone.neon.color.withValues(alpha: 0.65), blurRadius: 6),
    ],
  );

  @override
  Widget build(BuildContext context) => KeyHints.shown
      ? Text(command.keys, maxLines: 1, style: style(size))
      : const SizedBox.shrink();
}
