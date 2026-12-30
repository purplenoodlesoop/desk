import "package:desk/app/scroll/smooth_scroll.dart";
import "package:desk/claude/model/printed.dart";
import "package:desk/claude/model/threads.dart";
import "package:desk/claude/store/jumps.dart";
import "package:desk/claude/store/transcripts.dart";
import "package:desk/claude/widget/bring_back_line.dart";
import "package:desk/claude/widget/item_view.dart";
import "package:desk/claude/widget/items.dart";
import "package:desk/claude/widget/prompt_header.dart";
import "package:desk/claude/widget/user_message.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter/rendering.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

class TranscriptScroller extends StatefulWidget {
  const TranscriptScroller({
    required this.tab,
    required this.items,
    required this.streaming,
    required this.query,
    this.earlier = false,
    this.canBringBack = false,
    super.key,
  });

  final String tab;
  final IList<Item> items;
  final bool streaming;
  final String? query;

  /// The conversation goes on before [items]; more is asked for as the view
  /// nears the top.
  final bool earlier;

  /// What came after was gone back behind, and deskd has it still.
  final bool canBringBack;

  @override
  State<TranscriptScroller> createState() => _TranscriptScrollerState();
}

typedef _Built = ({Item item, IList<Item> family, Widget row});

typedef _Turn = ({List<Widget> rows, Widget sliver});

class _TranscriptScrollerState extends State<TranscriptScroller> {
  final _controller = SmoothScrollController(opensAtEnd: true);
  final Map<String, _Built> _built = {};
  final Map<String, _Turn> _turns = {};

  /// A tab opens at its end, and a list laid out from its top builds every
  /// turn to find the end: a long conversation took most of a second to
  /// show. So only its last turns are shown, at least [window] items, and
  /// earlier turns are added as the view nears the top. [_first] is the
  /// first turn shown.
  static const window = 60;
  String? _first;

  /// The turn that was first before earlier turns were added, and where on
  /// screen it was: the view moves until it is there again. The added turns'
  /// heights are estimates until laid out, so this can take a few passes.
  String? _moved;
  var _movedTop = 0.0;
  var _passes = 0;

  /// Each turn's key, kept for as long as the turn is shown, so a turn can be
  /// found on screen without wrapping it (rewrapping would rebuild it).
  final Map<String, GlobalKey> _keys = {};
  static const _leading = 4.0;

  /// The message a search chose, while it is being brought into view, and
  /// how many frames that has taken.
  String? _jumping;
  var _tries = 0;
  static const _maxTries = 60;

  @override
  void initState() {
    super.initState();
    _controller
      ..takeShift = _takeShift
      ..addListener(_nearTop);
    _lookUp();
  }

  @override
  void didUpdateWidget(TranscriptScroller old) {
    super.didUpdateWidget(old);
    if (old.items.firstOrNull?.id != widget.items.firstOrNull?.id) {
      _lookUp();
    }
  }

  /// Looks again once laid out: a page too short to fill the view is not
  /// scrolled, and one that came while the view was at the top is due now.
  void _lookUp() {
    if (!widget.earlier && widget.items.isEmpty) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _controller.hasClients) {
        _nearTop();
      }
    });
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_nearTop)
      ..dispose();
    super.dispose();
  }

  double _takeShift(double pixels) {
    final moved = _moved;
    final sliver = moved == null
        ? null
        : _keys[moved]?.currentContext?.findRenderObject();
    if (sliver is! RenderSliver) {
      return 0;
    }
    final shift = sliver.constraints.precedingScrollExtent - pixels - _movedTop;
    if (shift.abs() < 0.5 || ++_passes > 8) {
      _moved = null;
      return 0;
    }
    return shift;
  }

  IList<IList<Item>> _shown(IList<IList<Item>> turns) {
    var from = turns.indexWhere((turn) => turn.first.id == _first);
    if (from < 0) {
      from = _start(turns, turns.length);
      _first = turns.isEmpty ? null : turns[from].first.id;
    }
    return from == 0 ? turns : turns.sublist(from);
  }

  /// The first of the turns before [end] that together hold [window] items.
  static int _start(IList<IList<Item>> turns, int end) {
    var count = 0;
    var at = end;
    while (at > 0 && count < window) {
      at--;
      count += turns[at].length;
    }
    return at;
  }

  void _nearTop() {
    final position = _controller.position;
    if (_moved != null ||
        !position.hasContentDimensions ||
        position.pixels - position.minScrollExtent >
            position.viewportDimension * 1.5) {
      return;
    }
    _earlier();
  }

  void _earlier() {
    final turns = _rows.turns;
    final from = turns.indexWhere((turn) => turn.first.id == _first);
    if (from <= 0) {
      if (widget.earlier) {
        context.fire(earlierWanted, widget.tab);
      }
      return;
    }
    setState(() {
      _moved = _first;
      _movedTop = _leading - _controller.position.pixels;
      _passes = 0;
      _first = turns[_start(turns, from)].first.id;
    });
  }

  IList<Item> get _rows {
    final query = widget.query;
    return query == null || query.isEmpty
        ? widget.items.threaded.top
        : widget.items.matching(query);
  }

  Widget _row(Threaded threaded, Item item) {
    final family = threaded.family[item.id] ?? const IListConst<Item>([]);
    final built = _built[item.id];
    if (built != null &&
        identical(built.item, item) &&
        built.family.length == family.length &&
        built.family.indexed.every(
          (entry) => identical(entry.$2, family[entry.$1]),
        )) {
      return built.row;
    }
    final row = Padding(
      key: ValueKey(item.id),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
      child: ItemView(tab: widget.tab, item: item, family: family),
    );
    _built[item.id] = (item: item, family: family, row: row);
    return row;
  }

  Widget _turn(Threaded threaded, IList<Item> items) {
    final first = items.first;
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
      key: _keys.putIfAbsent(first.id, GlobalKey.new),
      slivers: [
        if (first.content case ItemContentUserText(:final userText)
            when first.printed == null) ...[
          PromptHeader(
            full: rows.first,
            compact: UserMessage(item: first, text: userText, compact: true),
          ),
          SliverList.list(children: rows.sublist(1)),
        ] else
          SliverList.list(children: rows),
      ],
    );
    _turns[first.id] = (rows: rows, sliver: sliver);
    return sliver;
  }

  /// Starts bringing [item] into view once it is in this conversation: its
  /// turn joins the turns shown, and the view moves to it after layout.
  void _jumpIfWanted(String? item) {
    final query = widget.query;
    if (item == null ||
        item == _jumping ||
        (query != null && query.isNotEmpty)) {
      return;
    }
    final turns = _rows.turns;
    final index = turns.indexWhere(
      (turn) => turn.any((each) => each.id == item),
    );
    if (index < 0) {
      return;
    }
    _jumping = item;
    _tries = 0;
    _moved = null;
    final from = turns.indexWhere((turn) => turn.first.id == _first);
    if (from < 0 || index < from) {
      _first = turns[index].first.id;
    }
    final turn = turns[index];
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _seek(turn.first.id, turn.first.id == item ? null : item),
    );
  }

  /// Moves to the turn, then down through it until the message is built and
  /// can be shown; a prompt is its turn's top.
  void _seek(String turn, String? item) {
    if (!mounted || _jumping == null) {
      return;
    }
    final position = _controller.position;
    final row = item == null || _tries == 0 ? null : _rowOf(item);
    if (row != null) {
      Scrollable.ensureVisible(row, alignment: 0.15);
      _finishJump();
      return;
    }
    final sliver = _keys[turn]?.currentContext?.findRenderObject();
    if (sliver is RenderSliver && _tries < _maxTries) {
      final target = _tries == 0
          ? sliver.constraints.precedingScrollExtent - _leading
          : position.pixels + position.viewportDimension * 0.8;
      position.jumpTo(
        target.clamp(position.minScrollExtent, position.maxScrollExtent),
      );
      _tries++;
      if (item == null) {
        _finishJump();
        return;
      }
      WidgetsBinding.instance
        ..addPostFrameCallback((_) => _seek(turn, item))
        ..scheduleFrame();
      return;
    }
    _finishJump();
  }

  void _finishJump() {
    _jumping = null;
    context.fire(jumpDone, widget.tab);
  }

  /// The built row of [item], found among this list's elements.
  BuildContext? _rowOf(String item) {
    final key = ValueKey(item);
    Element? found;
    void visit(Element element) {
      if (found != null) {
        return;
      }
      if (element.widget.key == key) {
        found = element;
        return;
      }
      element.visitChildren(visit);
    }

    (context as Element).visitChildren(visit);
    return found;
  }

  @override
  Widget build(BuildContext context) {
    _jumpIfWanted(context.state(jumps)[widget.tab]);
    final threaded = widget.items.threaded;
    final rows = _rows;
    if (_built.length > rows.length + 64) {
      final ids = {for (final item in rows) item.id};
      _built.removeWhere((id, _) => !ids.contains(id));
      _turns.removeWhere((id, _) => !ids.contains(id));
      _keys.removeWhere((id, _) => !ids.contains(id));
    }
    return CustomScrollView(
      controller: _controller,
      slivers: [
        const SliverToBoxAdapter(child: SizedBox(height: _leading)),
        for (final turn in _shown(rows.turns)) _turn(threaded, turn),
        if (widget.streaming)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(18, 6, 18, 0),
              child: Cursor(),
            ),
          ),
        if (widget.canBringBack && (widget.query ?? "").isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 0),
              child: BringBackLine(tab: widget.tab),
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
        if (at == 0 ||
            (item.content is ItemContentUserText && item.printed == null))
          at,
    ];
    return [
      for (final (index, start) in starts.indexed)
        sublist(start, index + 1 < starts.length ? starts[index + 1] : length),
    ].lock;
  }
}
