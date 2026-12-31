import "package:desk/app/family.dart";
import "package:desk/app/glyph.dart";
import "package:desk/app/symbol_glyph.dart";
import "package:desk/app/tone.dart";
import "package:desk/claude/widget/spinner.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:material_ui/material_ui.dart";

class AttentionDot extends StatelessWidget {
  const AttentionDot({required this.attention, this.size = 7, super.key});

  final Attention attention;
  final double size;

  @override
  Widget build(BuildContext context) => switch (attention) {
    Attention.ATTENTION_NEEDS_YOU => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Tone.amber.color,
        borderRadius: BorderRadius.circular(size),
      ),
    ),
    Attention.ATTENTION_UNSEEN => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Tone.accent.color,
        borderRadius: BorderRadius.circular(size),
      ),
    ),
    Attention.ATTENTION_UNSPECIFIED ||
    Attention.ATTENTION_NONE => const SizedBox.shrink(),
  };
}

/// Before the mark of a tab whose conversation was forked from another's.
class ForkSign extends StatelessWidget {
  const ForkSign({super.key});

  @override
  Widget build(BuildContext context) =>
      GlyphIcon(Glyph.fork, color: Tone.quiet.color, size: 11);
}

class KindMark extends StatelessWidget {
  const KindMark({
    required this.kind,
    required this.color,
    this.spinning = false,
    super.key,
  });

  final TabKind kind;
  final Color color;
  final bool spinning;

  @override
  Widget build(BuildContext context) => switch (kind) {
    TabKind.TAB_KIND_SHELL => Text(
      ">_",
      style: TextStyle(
        fontFamily: Family.mono.name,
        fontSize: 11,
        color: color,
        height: 1,
      ),
    ),
    _ when spinning => Spinner(color: color),
    TabKind.TAB_KIND_AGENT => SymbolGlyph("◆", color: color, size: 11),
    TabKind.TAB_KIND_UNSPECIFIED ||
    TabKind.TAB_KIND_CLAUDE => SymbolGlyph("✳", color: color),
  };
}
