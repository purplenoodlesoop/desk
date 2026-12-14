import "package:desk/app/when.dart";
import "package:desk/claude/widget/items.dart";
import "package:desk/claude/widget/plan.dart";
import "package:desk/claude/widget/requests.dart";
import "package:desk/claude/widget/tool_call.dart";
import "package:desk/claude/widget/user_message.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:material_ui/material_ui.dart";

class ItemView extends StatelessWidget {
  const ItemView({
    required this.tab,
    required this.item,
    required this.family,
    this.next,
    super.key,
  });

  final String tab;
  final Item item;
  final IList<Item> family;
  final DateTime? next;

  String get _thought {
    final start = item.at.time;
    final end = next;
    if (start == null || end == null) {
      return "thought";
    }
    return "thought ${end.difference(start).inSeconds} s";
  }

  @override
  Widget build(BuildContext context) => switch (item.whichContent()) {
    Item_Content.userText => UserMessage(item: item),
    Item_Content.assistantText => Prose(text: item.assistantText),
    Item_Content.thinking => Folded(
      foldKey: "$tab/${item.id}",
      label: _thought,
      child: Prose(text: item.thinking, color: const Color(0xFFA3A3A3)),
    ),
    Item_Content.toolCall => ToolCallView(
      tab: tab,
      call: item.toolCall,
      family: family,
    ),
    Item_Content.permission => PermissionView(
      tab: tab,
      request: item.permission,
    ),
    Item_Content.question => QuestionView(tab: tab, request: item.question),
    Item_Content.plan => PlanView(tab: tab, request: item.plan),
    Item_Content.compaction => NoteLine(
      text: item.compaction.isEmpty ? "Compacted" : item.compaction,
    ),
    Item_Content.notice => NoteLine(text: item.notice),
    Item_Content.interrupted => NoteLine(
      text: item.interrupted.isEmpty ? "Interrupted" : item.interrupted,
    ),
    Item_Content.notSet => const SizedBox.shrink(),
  };
}
