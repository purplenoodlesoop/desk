import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

typedef Threaded = ({IList<Item> top, IMap<String, IList<Item>> family});

extension Threads on IList<Item> {
  IList<Item> get topLevel =>
      where((item) => item.parentToolUseId.isEmpty).toIList();

  IList<Item> under(String toolUseId) =>
      where((item) => item.parentToolUseId == toolUseId).toIList();

  Threaded get threaded {
    final top = <Item>[];
    final family = <String, List<Item>>{};
    final roots = <String, String>{};
    for (final item in this) {
      final parent = item.parentToolUseId;
      final root = parent.isEmpty ? item.id : roots[parent];
      if (parent.isEmpty) {
        top.add(item);
      } else if (root != null) {
        family.putIfAbsent(root, () => []).add(item);
      }
      if (item.content case ItemContentToolCall(:final toolCall)
          when root != null) {
        roots[toolCall.toolUseId] = root;
      }
    }
    return (
      top: top.lock,
      family: family.map((id, items) => MapEntry(id, items.lock)).lock,
    );
  }

  IList<Item> matching(String query) {
    final wanted = query.toLowerCase();
    return topLevel
        .where((item) => item.text.toLowerCase().contains(wanted))
        .toIList();
  }
}

extension ItemText on Item {
  String get text => switch (content) {
    ItemContentUserText(:final userText) => userText,
    ItemContentAssistantText(:final assistantText) => assistantText,
    ItemContentThinking(:final thinking) => thinking,
    ItemContentToolCall(:final toolCall) =>
      "${toolCall.name} ${toolCall.summary} ${toolCall.result}",
    ItemContentPermission(:final permission) =>
      "${permission.toolName} ${permission.summary}",
    ItemContentQuestion(:final question) =>
      question.questions.map((q) => "${q.header} ${q.question}").join(" "),
    ItemContentPlan(:final plan) => plan.plan,
    ItemContentCompaction(:final compaction) => compaction,
    ItemContentNotice(:final notice) => notice,
    ItemContentInterrupted(:final interrupted) => interrupted,
    ItemContentClaudeNotice(:final claudeNotice) =>
      "${claudeNotice.summary} ${claudeNotice.text}",
    ItemContentWorkedMs() ||
    ItemContentAgentChange() ||
    ItemContentForkOrigin() => "",
    ItemContentNotSet() => "",
  };
}

extension DiffCounts on String {
  (int, int) get diffCounts => split("\n").fold((0, 0), (counts, line) {
    if (line.startsWith("+++") || line.startsWith("---")) {
      return counts;
    }
    if (line.startsWith("+")) {
      return (counts.$1 + 1, counts.$2);
    }
    if (line.startsWith("-")) {
      return (counts.$1, counts.$2 + 1);
    }
    return counts;
  });
}
