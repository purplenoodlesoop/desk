import "package:desk/app/family.dart";
import "package:material_ui/material_ui.dart";

class SymbolGlyph extends StatelessWidget {
  const SymbolGlyph(
    this.char, {
    required this.color,
    this.size = 13,
    super.key,
  });

  final String char;
  final Color color;
  final double size;

  static const _drop = {
    "·": 0.077,
    "✢": 0.212,
    "✳": 0.231,
    "✶": 0.25,
    "✻": 0.202,
    "✽": 0.202,
    "◆": 0.24,
  };

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: OverflowBox(
      maxWidth: size * 2,
      maxHeight: size * 2,
      child: Transform.translate(
        offset: Offset(0, size * (_drop[char] ?? 0)),
        child: Text(
          char,
          softWrap: false,
          overflow: TextOverflow.visible,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: Family.symbols.name,
            fontFamilyFallback: [Family.inter.name],
            fontSize: size,
            height: 1,
            color: color,
          ),
        ),
      ),
    ),
  );
}
