import "package:desk/app/tone.dart";
import "package:desk/claude/widget/items.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:material_ui/material_ui.dart";

class ClaudeNoticeView extends StatelessWidget {
  const ClaudeNoticeView({
    required this.tab,
    required this.item,
    required this.notice,
    super.key,
  });

  final String tab;
  final Item item;
  final ClaudeNotice notice;

  @override
  Widget build(BuildContext context) => notice.text.isEmpty
      ? NoteLine(text: notice.summary)
      : Folded(
          foldKey: "$tab/${item.id}",
          label: notice.summary,
          child: Prose(text: notice.text, color: Tone.muted.color),
        );
}
