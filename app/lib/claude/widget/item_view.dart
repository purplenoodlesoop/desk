import "package:desk/app/tone.dart";
import "package:desk/claude/model/printed.dart";
import "package:desk/claude/widget/claude_notice.dart";
import "package:desk/claude/widget/items.dart";
import "package:desk/claude/widget/passage.dart";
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
    super.key,
  });

  final String tab;
  final Item item;
  final IList<Item> family;

  @override
  Widget build(BuildContext context) => switch (item.content) {
    // The line of the compaction itself says it already.
    ItemContentUserText() when item.printed == "Compacted" =>
      const SizedBox.shrink(),
    ItemContentUserText() when item.printed != null => NoteLine(
      text: item.printed!,
    ),
    ItemContentUserText(:final userText) => UserMessage(
      item: item,
      text: userText,
      tab: tab,
    ),
    ItemContentAssistantText(:final assistantText) => Prose(
      text: assistantText,
    ),
    ItemContentThinking(:final thinking) => Folded(
      foldKey: "$tab/${item.id}",
      label: "Reasoning summary",
      child: Prose(text: thinking, color: Tone.muted.color),
    ),
    ItemContentToolCall(:final toolCall) => ToolCallView(
      tab: tab,
      call: toolCall,
      family: family,
    ),
    ItemContentPermission(:final permission) => PermissionView(
      tab: tab,
      request: permission,
    ),
    ItemContentQuestion(:final question) => QuestionView(
      tab: tab,
      request: question,
    ),
    ItemContentPlan(:final plan) => PlanView(tab: tab, request: plan),
    ItemContentCompaction(:final compaction) => NoteLine(
      text: compaction.isEmpty ? "Compacted" : compaction,
    ),
    ItemContentNotice(:final notice) => NoteLine(text: notice),
    ItemContentInterrupted(:final interrupted) => NoteLine(
      text: interrupted.isEmpty ? "Interrupted" : interrupted,
    ),
    ItemContentClaudeNotice(:final claudeNotice) => ClaudeNoticeView(
      tab: tab,
      item: item,
      notice: claudeNotice,
    ),
    ItemContentWorkedMs(:final workedMs) => NoteLine(
      text: worked(Duration(milliseconds: workedMs.toInt())),
    ),
    ItemContentAgentChange(:final agentChange) => AgentChangeLine(
      change: agentChange,
    ),
    ItemContentForkOrigin(:final forkOrigin) => ForkOriginLine(
      item: item,
      origin: forkOrigin,
    ),
    ItemContentNotSet() => const SizedBox.shrink(),
  };
}
