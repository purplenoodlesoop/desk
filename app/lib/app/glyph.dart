import "package:desk/app/family.dart";
import "package:desk/app/press.dart";
import "package:desk/app/tone.dart";
import "package:material_ui/material_ui.dart";

enum Glyph {
  add(0xEA60),
  more(0xEA7C),
  close(0xEA76),
  minus(0xEB3B),
  check(0xEAB2, 10),
  search(0xEA6D),
  right(0xEB56),
  below(0xEB57),
  zoom(0xF0616, 12),
  unzoom(0xF0615, 12),
  send(0xEBEA),
  media(0xEAEA),
  up(0xEAB7),
  back(0xEAB5),
  rewind(0xEAE2),
  fork(0xEA63),
  down(0xEAB4),
  stop(0xF04DB, 11);

  const Glyph(this.point, [this.size = 14]);

  final int point;
  final double size;

  static const _em = 1950 / 1200;
  static const _lift = 0.0575;

  String get char => String.fromCharCode(point);
}

class GlyphIcon extends StatelessWidget {
  const GlyphIcon(this.glyph, {required this.color, this.size, super.key});

  final Glyph glyph;
  final Color color;
  final double? size;

  @override
  Widget build(BuildContext context) {
    final size = this.size ?? glyph.size;
    final font = size * Glyph._em;
    return SizedBox.square(
      dimension: size,
      child: OverflowBox(
        maxWidth: font,
        maxHeight: font,
        child: Transform.translate(
          offset: Offset(0, font * Glyph._lift),
          child: Text(
            glyph.char,
            softWrap: false,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: Family.mono.name,
              fontSize: font,
              height: 1,
              color: color,
            ),
          ),
        ),
      ),
    );
  }
}

class GlyphButton extends StatelessWidget {
  const GlyphButton({
    required this.glyph,
    required this.onTap,
    this.lit = false,
    this.active = false,
    this.small = false,
    super.key,
  });

  final Glyph glyph;
  final VoidCallback? onTap;
  final bool lit;

  /// A state that is on, such as a zoom: the glyph in the accent colour.
  final bool active;
  final bool small;

  static const extent = 24.0;

  @override
  Widget build(BuildContext context) => Press(
    onTap: onTap,
    decoration: BoxDecoration(
      color: active
          ? Tone.accentWash.color
          : (lit ? Tone.edge.color : Tone.edge.color.withValues(alpha: 0)),
      borderRadius: BorderRadius.circular(small ? 5 : 7),
    ),
    hovered: BoxDecoration(
      color: Tone.edge.color,
      borderRadius: BorderRadius.circular(small ? 5 : 7),
    ),
    child: SizedBox.square(
      dimension: small ? 18 : extent,
      child: Center(
        child: GlyphIcon(
          glyph,
          color: active
              ? Tone.accent.color
              : (lit ? Tone.text.color : Tone.muted.color),
          size: small ? glyph.size * 0.75 : null,
        ),
      ),
    ),
  );
}
