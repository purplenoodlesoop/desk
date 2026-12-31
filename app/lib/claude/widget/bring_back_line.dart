import "package:desk/app/tone.dart";
import "package:desk/claude/store/actions.dart";
import "package:desk/claude/widget/items.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

/// At the end of a conversation that was gone back in, for as long as deskd has
/// what came after: the way to have it again.
class BringBackLine extends StatelessWidget {
  const BringBackLine({required this.tab, super.key});

  final String tab;

  @override
  Widget build(BuildContext context) => SelectionContainer.disabled(
    child: Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      children: [
        const NoteLine(
          text: "What came after this is laid aside until your next message.",
        ),
        TextButton(
          onPressed: () => context.fire(rewound, (tab, "")),
          style: TextButton.styleFrom(
            foregroundColor: Tone.accent.color,
            minimumSize: Size.zero,
            padding: const EdgeInsets.symmetric(vertical: 6),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            textStyle: DefaultTextStyle.of(context).style
                .copyWith(fontSize: 12, fontWeight: FontWeight.w600),
          ),
          child: const Text("Bring it back"),
        ),
      ],
    ),
  );
}
