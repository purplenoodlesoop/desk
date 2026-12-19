import "package:desk/app/family.dart";
import "package:desk/app/tone.dart";
import "package:flterm/flterm.dart";
import "package:material_ui/material_ui.dart";

extension TerminalLook on Family {
  TerminalTheme get terminal => TerminalTheme(
    palette: ColorPalette(
      ansiColors: Tone.brightness == Brightness.light ? _light : _dark,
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

  static const _light = [
    Color(0xFF27272A),
    Color(0xFFD12F45),
    Color(0xFF168A4A),
    Color(0xFFA86A00),
    Color(0xFF2F5FD0),
    Color(0xFFD63A8C),
    Color(0xFF138CA0),
    Color(0xFFD4D4D8),
    Color(0xFF71717A),
    Color(0xFFE0344A),
    Color(0xFF16A34A),
    Color(0xFFC27C00),
    Color(0xFF3B6FE8),
    Color(0xFFFF4FA3),
    Color(0xFF1BA3B8),
    Color(0xFFFFFFFF),
  ];

  static const _dark = [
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
  ];
}
