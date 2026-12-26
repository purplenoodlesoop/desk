import "dart:math";

import "package:caffeine/caffeine.dart";
import "package:desk/claude/store/jumps.dart";
import "package:desk/claude/store/transcripts.dart";
import "package:desk/claude/widget/prompt_header.dart";
import "package:desk/claude/widget/transcript_scroller.dart";
import "package:desk/claude/widget/user_message.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter/gestures.dart";
import "package:flutter/rendering.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";

final class _Chat {
  _Chat(this.tester);

  final WidgetTester tester;
  final List<Item> items = [
    for (var turn = 0; turn < 30; turn++) ...[
      Item(
        id: "u$turn",
        content: .userText("Prompt number $turn, asking something"),
      ),
      for (var step = 0; step < 8; step++)
        Item(
          id: "a$turn-$step",
          content: .assistantText("Reply $turn.$step. ${"Some words. " * 20}"),
        ),
    ],
  ];
  final List<double> painted = [];

  /// Turns still on the machine: asked for as the view nears the top.
  List<Item> away = [];
  final asks = <String>[];
  var _recording = false;

  static const frame = Duration(microseconds: 8333);

  ScrollPosition get position =>
      tester.state<ScrollableState>(find.byType(Scrollable).first).position;

  bool get atEnd => position.pixels >= position.maxScrollExtent - 0.5;

  Finder get compact => find.byWidgetPredicate(
    (widget) => widget is UserMessage && widget.compact,
  );

  String? get pinned => switch (compact.hitTestable().evaluate().toList()) {
    [final element] =>
      ((element.widget as UserMessage).item.content as ItemContentUserText)
          .userText,
    _ => null,
  };

  int get turnsShown =>
      find.byType(PromptHeader, skipOffstage: false).evaluate().length;

  /// Scrolls to the top until every turn is shown.
  Future<void> loadAll() async {
    while (turnsShown < 30) {
      position.jumpTo(position.minScrollExtent);
      await frames(2);
    }
  }

  double turnStart(int turn) => (tester.renderObject(
    find.byType(PromptHeader, skipOffstage: false).at(turn),
  ) as RenderSliver).constraints.precedingScrollExtent;

  Future<void> show() async {
    if (!_recording) {
      _recording = true;
      tester.view
        ..physicalSize = const Size(700, 600)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      addTearDown(() => _recording = false);
      tester.binding.addPersistentFrameCallback((_) {
        if (_recording && find.byType(Scrollable).evaluate().isNotEmpty) {
          painted.add(position.pixels);
        }
      });
    }
    await tester.pumpWidget(
      Caffeine(
        scopeFactory: (_) => Scope()
          ..read(
            Store<bool>.accum((ctx) {
              ctx.on(earlierWanted).run(asks.add);
              return true;
            }),
          ),
        child: MaterialApp(
          home: Material(
            child: TranscriptScroller(
              tab: "t",
              earlier: away.isNotEmpty,
              items: items.lock,
              streaming: false,
              query: null,
            ),
          ),
        ),
      ),
      duration: frame,
    );
  }

  Future<void> frames(int count) async {
    for (var at = 0; at < count; at++) {
      await tester.pump(frame);
    }
  }

  Future<void> grow(String text) async {
    final last = items.last;
    if (last.content case ItemContentAssistantText(:final assistantText)) {
      items.last = Item(
        id: last.id,
        content: .assistantText("$assistantText$text"),
      );
    } else {
      items.add(Item(id: "${last.id}-reply", content: .assistantText(text)));
    }
    await show();
  }

  Future<void> add(Item item) async {
    items.add(item);
    await show();
  }

  Future<void> swipe(double speed) async {
    final pointer = TestPointer(9, PointerDeviceKind.trackpad);
    final at = tester.getCenter(find.byType(TranscriptScroller));
    await tester.sendEventToBinding(pointer.panZoomStart(at));
    for (var i = 1; i <= 12; i++) {
      await tester.sendEventToBinding(
        pointer.panZoomUpdate(
          at,
          pan: Offset(0, -speed * i * frame.inMicroseconds / 1e6),
          timeStamp: frame * i,
        ),
      );
      await tester.pump(frame);
    }
    await tester.sendEventToBinding(pointer.panZoomEnd(timeStamp: frame * 13));
  }
}

void main() {
  testWidgets(
    "at the bottom, the view follows every kind of growth",
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
    (tester) async {
      final chat = _Chat(tester);
      await chat.show();
      await chat.frames(2);
      expect(chat.atEnd, isTrue);
      for (var at = 0; at < 20; at++) {
        await chat.grow(" streamed words $at" * 3);
        await chat.frames(30);
        expect(chat.atEnd, isTrue, reason: "growth $at");
      }
      await chat.add(
        Item(id: "new", content: .assistantText("A new step.\n\n" * 6)),
      );
      await chat.frames(30);
      expect(chat.atEnd, isTrue, reason: "new item");
      await chat.add(
        Item(id: "u-new", content: const .userText("Another prompt")),
      );
      await chat.add(
        Item(id: "new2", content: .assistantText("Its reply.\n\n" * 6)),
      );
      await chat.frames(30);
      expect(chat.atEnd, isTrue, reason: "new turn");
    },
  );

  testWidgets(
    "at the bottom, a new line slides in over several frames, never snaps",
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
    (tester) async {
      final chat = _Chat(tester);
      await chat.show();
      await chat.frames(2);
      final before = chat.position.maxScrollExtent;
      final from = chat.painted.length;
      await chat.add(
        Item(id: "line", content: const .assistantText("One more line.")),
      );
      await chat.frames(30);
      final grown = chat.position.maxScrollExtent - before;
      final moves = chat.painted.sublist(from);
      final steps = [
        for (var at = 1; at < moves.length; at++) moves[at] - moves[at - 1],
      ];
      expect(chat.atEnd, isTrue);
      expect(grown, greaterThan(10));
      expect(steps.reduce(max), lessThan(grown * 0.5), reason: "$steps");
    },
  );

  testWidgets(
    "a glide keeps its pace while new steps stream in",
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
    (tester) async {
      final chat = _Chat(tester);
      await chat.show();
      await chat.frames(2);
      await chat.swipe(-1500);
      await chat.frames(4);
      final from = chat.painted.length;
      for (var at = 0; at < 20; at++) {
        await chat.grow(" streamed words $at" * 3);
      }
      final glide = chat.painted.sublist(from - 1);
      final steps = [
        for (var at = 1; at < glide.length; at++) glide[at] - glide[at - 1],
      ];
      for (var at = 1; at < steps.length; at++) {
        expect(steps[at], lessThan(-1), reason: "$steps");
        expect(steps[at] / steps[at - 1], closeTo(1, 0.1), reason: "$steps");
      }
    },
  );

  testWidgets(
    "growth during a glide into the bottom and its bounce is followed",
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
    (tester) async {
      final chat = _Chat(tester);
      await chat.show();
      chat.position.jumpTo(chat.position.maxScrollExtent - 300);
      await chat.frames(2);
      await chat.swipe(3000);
      for (var at = 0; at < 120; at++) {
        await chat.grow(" more $at");
      }
      await chat.frames(120);
      expect(chat.atEnd, isTrue);
      await chat.grow(" after");
      await chat.frames(30);
      expect(chat.atEnd, isTrue);
    },
  );

  testWidgets(
    "scrolled up, growth never moves what is read; at the bottom again, "
    "it is followed",
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
    (tester) async {
      final chat = _Chat(tester);
      await chat.show();
      await chat.swipe(-1500);
      await chat.frames(240);
      expect(chat.atEnd, isFalse);
      final pixels = chat.position.pixels;
      for (var at = 0; at < 20; at++) {
        await chat.grow(" streamed $at" * 4);
      }
      await chat.add(
        Item(id: "new", content: .assistantText("A new step.\n\n" * 6)),
      );
      await chat.add(
        Item(id: "u-new", content: const .userText("Another prompt")),
      );
      expect(chat.position.pixels, pixels);
      await chat.swipe(4000);
      await chat.frames(240);
      expect(chat.atEnd, isTrue);
      await chat.grow(" resumed" * 8);
      await chat.frames(30);
      expect(chat.atEnd, isTrue);
    },
  );

  testWidgets(
    "the prompt of the turn under the top is pinned, and a tap on it goes "
    "to the turn's start",
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
    (tester) async {
      final chat = _Chat(tester);
      await chat.show();
      await chat.frames(2);
      expect(chat.pinned, startsWith("Prompt number 29"));
      await chat.loadAll();
      final start = chat.turnStart(12);
      chat.position.jumpTo(start + 200);
      await chat.frames(2);
      expect(chat.pinned, startsWith("Prompt number 12"));
      await tester.tap(chat.compact.hitTestable());
      await chat.frames(60);
      expect(chat.position.pixels, closeTo(start, 0.5));
      expect(chat.pinned, isNull);
      chat.position.jumpTo(start - 50);
      await chat.frames(2);
      expect(chat.pinned, startsWith("Prompt number 11"));
    },
  );

  testWidgets(
    "a long conversation opens with only its last turns, and nearing the top "
    "adds earlier ones without moving what is read",
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
    (tester) async {
      final chat = _Chat(tester);
      await chat.show();
      await chat.frames(2);
      final opened = chat.turnsShown;
      expect(opened, lessThan(30));
      expect(chat.atEnd, isTrue);
      final read = find.text("Prompt number ${30 - opened}, asking something");
      chat.position.jumpTo(chat.position.minScrollExtent + 40);
      await tester.pump();
      final before = tester.getTopLeft(read.first).dy;
      await chat.frames(30);
      expect(chat.turnsShown, greaterThan(opened));
      expect(tester.getTopLeft(read.first).dy, closeTo(before, 0.5));
    },
  );

  testWidgets(
    "turns still on the machine are asked for near the top of those here, and "
    "their arrival moves nothing that is read",
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
    (tester) async {
      final chat = _Chat(tester);
      // Seven turns here, so all are shown; the 23 before are not loaded.
      chat
        ..away = chat.items.sublist(0, 23 * 9)
        ..items.removeRange(0, 23 * 9);
      await chat.show();
      await chat.frames(3);
      expect(chat.turnsShown, 7);
      expect(chat.asks, isEmpty, reason: "the end is far from the top");
      final read = find.text("Prompt number 23, asking something");
      chat.position.jumpTo(chat.position.minScrollExtent + 40);
      await chat.frames(2);
      expect(chat.asks, contains("t"));
      final before = tester.getTopLeft(read.first).dy;
      chat
        ..items.insertAll(0, chat.away)
        ..away = [];
      await chat.show();
      await chat.frames(30);
      expect(chat.turnsShown, greaterThan(7));
      expect(tester.getTopLeft(read.first).dy, closeTo(before, 0.5));
    },
  );

  testWidgets("a message chosen from a search is brought into view, even far "
      "above the turns shown, and the tab is done showing it", (tester) async {
    final chat = _Chat(tester);
    await chat.show();
    await chat.frames(3);
    final context = tester.element(find.byType(TranscriptScroller));
    for (final item in ["a2-5", "u1", "a27-7"]) {
      await context.fire(jumpWanted, ("t", item)).settled;
      await chat.frames(40);
      final row = find.byKey(ValueKey(item)).hitTestable();
      expect(row, findsWidgets, reason: item);
      final rect = tester.getRect(row.first);
      expect(rect.top, inInclusiveRange(-1, 600), reason: item);
      expect(context.state(jumps, listen: false), isEmpty);
    }
  });
}
