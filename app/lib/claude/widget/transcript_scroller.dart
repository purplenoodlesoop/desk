import "package:desk/app/scroll/follow_end_physics.dart";
import "package:desk/app/scroll/smooth_scroll.dart";
import "package:desk/claude/model/threads.dart";
import "package:desk/claude/widget/item_view.dart";
import "package:desk/claude/widget/items.dart";
import "package:desk/claude/widget/prompt_header.dart";
import "package:desk/claude/widget/user_message.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:material_ui/material_ui.dart";

class TranscriptScroller extends StatefulWidget {
  const TranscriptScroller({
    required this.tab,
    required this.items,
    required this.streaming,
    required this.query,
    super.key,
  });

  final String tab;
  final IList<Item> items;
  final bool streaming;
  final String? query;

  @override
  State<TranscriptScroller> createState() => _TranscriptScrollerState();
}

typedef _Built = ({Item item, IList<Item> family, DateTime? next, Widget row});

typedef _Turn = ({List<Widget> rows, Widget sliver});

class _TranscriptScrollerState extends State<TranscriptScroller> {
  final _controller = SmoothScrollController(opensAtEnd: true);
  final Map<String, _Built> _built = {};
  final Map<String, _Turn> _turns = {};

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _row(Threaded threaded, Item item) {
    final family = threaded.family[item.id] ?? const IListConst<Item>([]);
    final next = threaded.next[item.id];
    final built = _built[item.id];
    if (built != null &&
        identical(built.item, item) &&
        built.next == next &&
        built.family.length == family.length &&
        built.family.indexed.every(
          (entry) => identical(entry.$2, family[entry.$1]),
        )) {
      return built.row;
    }
    final row = Padding(
      key: ValueKey(item.id),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
      child: ItemView(tab: widget.tab, item: item, family: family, next: next),
    );
    _built[item.id] = (item: item, family: family, next: next, row: row);
    return row;
  }

  Widget _turn(Threaded threaded, IList<Item> items) {
    final first = items.first;
    final prompt = first.hasUserText() ? first : null;
    final rows = [for (final item in items) _row(threaded, item)];
    final cached = _turns[first.id];
    if (cached != null &&
        cached.rows.length == rows.length &&
        rows.indexed.every(
          (entry) => identical(entry.$2, cached.rows[entry.$1]),
        )) {
      return cached.sliver;
    }
    final sliver = SliverMainAxisGroup(
      key: ValueKey(first.id),
      slivers: [
        if (prompt != null)
          PromptHeader(
            full: rows.first,
            compact: UserMessage(item: prompt, compact: true),
          ),
        SliverList.list(children: prompt == null ? rows : rows.sublist(1)),
      ],
    );
    _turns[first.id] = (rows: rows, sliver: sliver);
    return sliver;
  }

  @override
  Widget build(BuildContext context) {
    final threaded = widget.items.threaded;
    final query = widget.query;
    final rows = query == null || query.isEmpty
        ? threaded.top
        : widget.items.matching(query);
    if (_built.length > rows.length + 64) {
      final ids = {for (final item in rows) item.id};
      _built.removeWhere((id, _) => !ids.contains(id));
      _turns.removeWhere((id, _) => !ids.contains(id));
    }
    return CustomScrollView(
      controller: _controller,
      physics: const FollowEndPhysics(),
      slivers: [
        const SliverToBoxAdapter(child: SizedBox(height: 4)),
        for (final turn in rows.turns) _turn(threaded, turn),
        if (widget.streaming)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(18, 6, 18, 0),
              child: Cursor(),
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 12)),
      ],
    );
  }
}

extension Turns on IList<Item> {
  IList<IList<Item>> get turns {
    final starts = [
      for (final (at, item) in indexed)
        if (at == 0 || item.hasUserText()) at,
    ];
    return [
      for (final (index, start) in starts.indexed)
        sublist(start, index + 1 < starts.length ? starts[index + 1] : length),
    ].lock;
  }
}
