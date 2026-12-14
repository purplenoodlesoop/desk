import "package:desk/app/family.dart";
import "package:desk/app/tone.dart";
import "package:flterm/flterm.dart";
import "package:material_ui/material_ui.dart";

extension TerminalLook on Family {
  TerminalTheme get terminal => TerminalTheme(
    palette: ColorPalette(
      ansiColors: const [
        Color(0xFF1A1A1A),
        Color(0xFFFF6B6B),
        Color(0xFF7EF0A8),
        Color(0xFFFFD166),
        Color(0xFF7AA2F7),
        Color(0xFFB36BFF),
        Color(0xFF6FD6E8),
        Color(0xFFD4D4D4),
        Color(0xFF8A8A8A),
        Color(0xFFFF8A8A),
        Color(0xFFA6F5C2),
        Color(0xFFFFE08A),
        Color(0xFFA3BFFA),
        Color(0xFFD4A8FF),
        Color(0xFF9EE7F2),
        Color(0xFFFFFFFF),
      ],
      background: Tone.raised.color,
      foreground: Tone.text.color,
    ),
    fontFamily: name,
    fontFamilyFallback: const [],
    cursor: CursorTheme(color: DynamicColor.fixed(Tone.text.color)),
    selection: SelectionTheme(
      background: DynamicColor.fixed(Tone.accent.color.withValues(alpha: 0.35)),
    ),
  );
}
