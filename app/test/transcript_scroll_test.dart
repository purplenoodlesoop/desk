import "package:caffeine/caffeine.dart";
import "package:desk/app/scroll/pan_resampling.dart";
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

class _Binding extends AutomatedTestWidgetsFlutterBinding with PanResampling {}

final class _Chat {
  _Chat(this.tester);

  final WidgetTester tester;
  final List<Item> items = [
    for (var turn = 0; turn < 30; turn++) ...[
      Item(id: "u$turn", userText: "Prompt number $turn, asking something"),
      for (var step = 0; step < 8; step++)
        Item(
          id: "a$turn-$step",
          assistantText: "Reply $turn.$step. ${"Some words. " * 20}",
        ),
    ],
  ];
  final List<double> painted = [];
  var _recording = false;

  static const frame = Duration(microseconds: 8333);

  ScrollPosition get position =>
      tester.state<ScrollableState>(find.byType(Scrollable).first).position;

  bool get atEnd => position.pixels >= position.maxScrollExtent - 0.5;

  Finder get compact => find.byWidgetPredicate(
    (widget) => widget is UserMessage && widget.compact,
  );

  String? get pinned => switch (compact.hitTestable().evaluate().toList()) {
    [final element] => (element.widget as UserMessage).item.userText,
    _ => null,
  };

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
        scopeFactory: (_) => Scope(),
        child: MaterialApp(
          home: Material(
            child: TranscriptScroller(
              tab: "t",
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
    final last = items.removeLast();
    items.add(Item(id: last.id, assistantText: "${last.assistantText}$text"));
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
  _Binding();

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
        expect(chat.atEnd, isTrue, reason: "growth $at");
      }
      await chat.add(Item(id: "new", assistantText: "A new step.\n\n" * 6));
      expect(chat.atEnd, isTrue, reason: "new item");
      await chat.add(Item(id: "u-new", userText: "Another prompt"));
      await chat.add(Item(id: "new2", assistantText: "Its reply.\n\n" * 6));
      expect(chat.atEnd, isTrue, reason: "new turn");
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
      await chat.add(Item(id: "new", assistantText: "A new step.\n\n" * 6));
      await chat.add(Item(id: "u-new", userText: "Another prompt"));
      expect(chat.position.pixels, pixels);
      await chat.swipe(4000);
      await chat.frames(240);
      expect(chat.atEnd, isTrue);
      await chat.grow(" resumed" * 8);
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
}
