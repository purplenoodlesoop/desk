import "package:desk/app/family.dart";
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
        borderRadius: BorderRadius.circular(size),
        border: Border.all(color: Tone.accent.color, width: 1.5),
      ),
    ),
    Attention.ATTENTION_UNSPECIFIED ||
    Attention.ATTENTION_NONE => const SizedBox.shrink(),
  };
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
