import "package:desk/app/family.dart";
import "package:desk/app/tone.dart";
import "package:flterm/flterm.dart";
import "package:material_ui/material_ui.dart";

extension TerminalLook on Family {
  TerminalTheme get terminal => _dark ? _neowave : _lightTheme;

  static bool get _dark => Tone.brightness == Brightness.dark;

  /// The card behind a shell: the terminal's own background.
  static Color get ground => _dark ? _neowaveBackground : Tone.raised.color;

  TerminalTheme get _lightTheme => TerminalTheme(
    palette: ColorPalette(
      ansiColors: _light,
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

  /// Neowave, the owner's kitty theme, for the dark look.
  TerminalTheme get _neowave => TerminalTheme(
    palette: ColorPalette(
      ansiColors: _neowaveColors,
      background: _neowaveBackground,
      foreground: const Color(0xFF00FFFF),
    ),
    fontFamily: name,
    fontFamilyFallback: const [],
    cursor: const CursorTheme(
      color: DynamicColor.fixed(Color(0xFF00FFFF)),
      text: DynamicColor.fixed(_neowaveBackground),
    ),
    selection: const SelectionTheme(
      background: DynamicColor.fixed(Color(0xFF50FF50)),
      foreground: DynamicColor.fixed(Color(0xFF000000)),
    ),
  );

  static const _neowaveBackground = Color(0xFF161021);

  static const _neowaveColors = [
    Color(0xFF123E7C),
    Color(0xFFFF0000),
    Color(0xFFDF00DF),
    Color(0xFFFF7F00),
    Color(0xFF00FF00),
    Color(0xFFC11CD1),
    Color(0xFF0AFDF6),
    Color(0xFFD7D7D5),
    Color(0xFF1C61C2),
    Color(0xFFFF0000),
    Color(0xFFDF00DF),
    Color(0xFFFF7F00),
    Color(0xFF00FF00),
    Color(0xFF711C91),
    Color(0xFF0AFDF6),
    Color(0xFFD7D7D5),
  ];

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
}
