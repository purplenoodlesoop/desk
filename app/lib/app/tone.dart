import "package:material_ui/material_ui.dart";

enum Tone {
  ground(Color(0xFF000000)),
  card(Color(0xFF0B0B0B)),
  sheet(Color(0xFF0E0E0E)),
  raised(Color(0xFF121212)),
  panel(Color(0xFF171717)),
  well(Color(0xFF1A1A1A)),
  chip(Color(0xFF1C1C1C)),
  box(Color(0xFF1F1F1F)),
  field(Color(0xFF222222)),
  edge(Color(0xFF262626)),
  pill(Color(0xFF292929)),
  rule(Color(0xFF2A2A2A)),
  frame(Color(0xFF1C1C1C)),
  text(Color(0xFFF5F5F5)),
  bright(Color(0xFFFFFFFF)),
  soft(Color(0xFFD4D4D4)),
  prose(Color(0xFFBDBDBD)),
  muted(Color(0xFFA3A3A3)),
  quiet(Color(0xFF8A8A8A)),
  faint(Color(0xFF6B6B6B)),
  accent(Color(0xFFB36BFF)),
  accentWash(Color(0xFF2A1844)),
  neon(Color(0xFFC77DFF)),
  amber(Color(0xFFFFB800)),
  amberRing(Color(0xFF4D3A10)),
  red(Color(0xFFFF4D5E)),
  added(Color(0xFF4ADE80)),
  removed(Color(0xFFFF6B6B)),
  addedLine(Color(0xFF7EF0A8)),
  addedWash(Color(0xFF0A1F12)),
  removedLine(Color(0xFFFF8A8A)),
  removedWash(Color(0xFF260B0E));

  const Tone(this.color);

  final Color color;
}
