import "package:desk/app/when.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

typedef Threaded = ({
  IList<Item> top,
  IMap<String, IList<Item>> family,
  IMap<String, DateTime> next,
});

extension Threads on IList<Item> {
  IList<Item> get topLevel =>
      where((item) => item.parentToolUseId.isEmpty).toIList();

  IList<Item> under(String toolUseId) =>
      where((item) => item.parentToolUseId == toolUseId).toIList();

  Threaded get threaded {
    final top = <Item>[];
    final family = <String, List<Item>>{};
    final roots = <String, String>{};
    final next = <String, DateTime>{};
    Item? previous;
    for (final item in this) {
      final at = item.at.time;
      if (previous != null && at != null) {
        next[previous.id] = at;
      }
      previous = item;
      final parent = item.parentToolUseId;
      final root = parent.isEmpty ? item.id : roots[parent];
      if (parent.isEmpty) {
        top.add(item);
      } else if (root != null) {
        family.putIfAbsent(root, () => []).add(item);
      }
      if (root != null && item.hasToolCall()) {
        roots[item.toolCall.toolUseId] = root;
      }
    }
    return (
      top: top.lock,
      family: family.map((id, items) => MapEntry(id, items.lock)).lock,
      next: next.lock,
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
  String get text => switch (whichContent()) {
    Item_Content.userText => userText,
    Item_Content.assistantText => assistantText,
    Item_Content.thinking => thinking,
    Item_Content.toolCall =>
      "${toolCall.name} ${toolCall.summary} ${toolCall.result}",
    Item_Content.permission => "${permission.toolName} ${permission.summary}",
    Item_Content.question =>
      question.questions.map((q) => "${q.header} ${q.question}").join(" "),
    Item_Content.plan => plan.plan,
    Item_Content.compaction => compaction,
    Item_Content.notice => notice,
    Item_Content.interrupted => interrupted,
    Item_Content.notSet => "",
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
