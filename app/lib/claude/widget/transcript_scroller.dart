import "dart:math";

import "package:desk/app/scroll/anchoring.dart";
import "package:desk/app/scroll/smooth_scroll.dart";
import "package:desk/claude/model/threads.dart";
import "package:desk/claude/widget/item_view.dart";
import "package:desk/claude/widget/items.dart";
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

class _TranscriptScrollerState extends State<TranscriptScroller> {
  final _controller = SmoothScrollController(sticks: true);
  final _center = GlobalKey();
  final Map<String, _Built> _built = {};
  int? _anchor;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _row(Threaded threaded, Item item, {required bool grows}) {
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
    final row = _Row(
      key: ValueKey(item.id),
      controller: grows ? _controller : null,
      child: ItemView(tab: widget.tab, item: item, family: family, next: next),
    );
    _built[item.id] = (item: item, family: family, next: next, row: row);
    return row;
  }

  @override
  Widget build(BuildContext context) {
    final threaded = widget.items.threaded;
    final query = widget.query;
    final rows = query == null || query.isEmpty
        ? threaded.top
        : widget.items.matching(query);
    final anchor = min(_anchor ??= max(0, rows.length - 1), rows.length);
    final positions = {for (final (at, item) in rows.indexed) item.id: at};
    if (_built.length > rows.length + 64) {
      _built.removeWhere((id, _) => !positions.containsKey(id));
    }
    int? above(Key key) => switch (key) {
      ValueKey<String>(:final value) => switch (positions[value]) {
        final int at when at < anchor => anchor - 1 - at,
        _ => null,
      },
      _ => null,
    };
    int? below(Key key) => switch (key) {
      ValueKey<String>(:final value) => switch (positions[value]) {
        final int at when at >= anchor => at - anchor,
        _ => null,
      },
      _ => null,
    };
    return CustomScrollView(
      controller: _controller,
      center: _center,
      anchor: 1,
      slivers: [
        AboveProbe(controller: _controller),
        const SliverToBoxAdapter(child: SizedBox(height: 4)),
        SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) =>
                _row(threaded, rows[anchor - 1 - index], grows: true),
            childCount: anchor,
            findChildIndexCallback: above,
          ),
        ),
        SliverList(
          key: _center,
          delegate: SliverChildBuilderDelegate(
            (context, index) =>
                _row(threaded, rows[anchor + index], grows: false),
            childCount: rows.length - anchor,
            findChildIndexCallback: below,
          ),
        ),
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

class _Row extends StatelessWidget {
  const _Row({required this.controller, required this.child, super.key});

  final SmoothScrollController? controller;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final padded = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
      child: child,
    );
    final controller = this.controller;
    return controller == null
        ? padded
        : Grows(controller: controller, child: padded);
  }
}
