import "package:material_ui/material_ui.dart";

/// desk's colours, each with a dark and a light value. The light look uses
/// turquoise as the accent and bubble gum for shortcuts and highlights.
enum Tone {
  ground(Color(0xFF000000), Color(0xFFEDEDF0)),
  card(Color(0xFF0B0B0B), Color(0xFFFFFFFF)),
  sheet(Color(0xFF0E0E0E), Color(0xFFFCFCFD)),
  raised(Color(0xFF121212), Color(0xFFF7F7F9)),
  panel(Color(0xFF171717), Color(0xFFF4F4F6)),
  well(Color(0xFF1A1A1A), Color(0xFFF1F1F4)),
  chip(Color(0xFF1C1C1C), Color(0xFFFFFFFF)),
  box(Color(0xFF1F1F1F), Color(0xFFEFEFF2)),
  field(Color(0xFF222222), Color(0xFFECECF0)),
  edge(Color(0xFF262626), Color(0xFFE3E3E8)),
  pill(Color(0xFF292929), Color(0xFFDDDDE3)),
  rule(Color(0xFF2A2A2A), Color(0xFFE1E1E6)),
  frame(Color(0xFF1C1C1C), Color(0xFFE4E4E9)),
  text(Color(0xFFF5F5F5), Color(0xFF18181B)),
  bright(Color(0xFFFFFFFF), Color(0xFF000000)),
  soft(Color(0xFFD4D4D4), Color(0xFF27272A)),
  prose(Color(0xFFBDBDBD), Color(0xFF3F3F46)),
  muted(Color(0xFFA3A3A3), Color(0xFF52525B)),
  quiet(Color(0xFF8A8A8A), Color(0xFF71717A)),
  faint(Color(0xFF6B6B6B), Color(0xFFA1A1AA)),
  accent(Color(0xFFB36BFF), Color(0xFF1597AC)),
  accentWash(Color(0xFF2A1844), Color(0xFFD3F0F5)),
  neon(Color(0xFFC77DFF), Color(0xFFFF4FA3)),
  amber(Color(0xFFFFB800), Color(0xFFC27C00)),
  amberRing(Color(0xFF4D3A10), Color(0xFFF5DFAE)),
  red(Color(0xFFFF4D5E), Color(0xFFE0344A)),
  added(Color(0xFF4ADE80), Color(0xFF16A34A)),
  removed(Color(0xFFFF6B6B), Color(0xFFDC2626)),
  addedLine(Color(0xFF7EF0A8), Color(0xFF15803D)),
  addedWash(Color(0xFF0A1F12), Color(0xFFE6F6EC)),
  removedLine(Color(0xFFFF8A8A), Color(0xFFB91C1C)),
  removedWash(Color(0xFF260B0E), Color(0xFFFDECEC)),
  shadow(Color(0xA6000000), Color(0x26000000)),
  amberHover(Color(0xFFFFC633), Color(0xFFD98C00)),
  linkHover(Color(0xFFD4A8FF), Color(0xFF0E7C8F)),
  codeKeyword(Color(0xFFC792FF), Color(0xFFC2297A)),
  codeString(Color(0xFF8FE3A8), Color(0xFF1B7F42)),
  codeName(Color(0xFF82B8FF), Color(0xFF2460C9)),
  codeType(Color(0xFF6FD9E5), Color(0xFF0E7C8F)),
  codeValue(Color(0xFFFF9BC8), Color(0xFF7A3FC4)),
  codeEscape(Color(0xFFD9F2A6), Color(0xFF5B7300)),
  codeEffect(Color(0xFFFFA270), Color(0xFFB8480F)),
  codeClass(Color(0xFFA9B6FF), Color(0xFF4A52C8)),
  codeVariant(Color(0xFFF2D488), Color(0xFF7D6100)),
  codeVariable(Color(0xFFB4E6EC), Color(0xFF3A7682)),
  codeModule(Color(0xFF9DB0C6), Color(0xFF56697F)),
  codeParameter(Color(0xFFEADFCB), Color(0xFF5C4A2C)),
  codeField(Color(0xFFBCD0E6), Color(0xFF3A5474));

  const Tone(this.dark, this.light);

  final Color dark;
  final Color light;

  /// The look in use. desk follows the macOS appearance: the app sets this
  /// before building, and rebuilds everything when it changes.
  static Brightness brightness = Brightness.dark;

  Color get color => brightness == Brightness.dark ? dark : light;
}
