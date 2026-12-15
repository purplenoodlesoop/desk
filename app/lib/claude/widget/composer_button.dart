import "package:desk/app/glyph.dart";
import "package:desk/keyboard/model/hint.dart";
import "package:desk/keyboard/widget/tip.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:material_ui/material_ui.dart";

class ComposerButton extends StatelessWidget {
  const ComposerButton({
    required this.hint,
    required this.glyph,
    required this.onTap,
    super.key,
  });

  final Hint hint;
  final Glyph glyph;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: GlyphButton.extent,
    height: 18,
    child: OverflowBox(
      maxHeight: GlyphButton.extent,
      child: Tip(
        hints: IList([hint]),
        child: GlyphButton(glyph: glyph, onTap: onTap),
      ),
    ),
  );
}
