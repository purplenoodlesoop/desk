import "package:desk/app/glyph.dart";
import "package:desk/app/menu.dart";
import "package:desk/app/tone.dart";
import "package:material_ui/material_ui.dart";

class MenuButton extends StatelessWidget {
  const MenuButton({
    required this.glyph,
    required this.entries,
    this.alignEnd = false,
    super.key,
  });

  final Glyph glyph;
  final List<Widget> entries;
  final bool alignEnd;

  static const width = 190.0;

  @override
  Widget build(BuildContext context) => Menu(
    offset: Offset(alignEnd ? GlyphButton.extent - width : 0, 4),
    style: const MenuStyle(minimumSize: WidgetStatePropertyAll(Size(width, 0))),
    entries: entries,
    builder: (context, menu, _) => GlyphButton(
      glyph: glyph,
      lit: menu.isOpen,
      onTap: () => menu.isOpen ? menu.close() : menu.open(),
    ),
  );
}

class MenuRule extends StatelessWidget {
  const MenuRule({super.key});

  @override
  Widget build(BuildContext context) => Container(
    height: 1,
    margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
    color: Tone.rule.color,
  );
}
