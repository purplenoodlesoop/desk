import "package:desk/app/calm_frames.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";

class _Binding extends AutomatedTestWidgetsFlutterBinding with CalmFrames {
  @override
  DateTime get now => inTest ? clock.now() : super.now;
}

/// Between two touches: the beat that one test waits for is not there in the
/// next, and the end of a test waits for none.
void _test(String what, Future<void> Function(WidgetTester tester) body) =>
    testWidgets(what, (tester) async {
      tester.binding
        ..handlePointerEvent(const PointerHoverEvent())
        ..scheduleFrame();
      await tester.pump(const Duration(seconds: 1));
      await body(tester);
      await tester.pump(const Duration(seconds: 1));
      tester.binding.handlePointerEvent(const PointerHoverEvent());
    });

/// Counts the frames of a second in which three things change on their own,
/// each every [every], and none with another.
Future<int> _frames(WidgetTester tester, Duration every) async {
  final said = [for (var at = 0; at < 3; at++) ValueNotifier(0)];
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Column(
        children: [
          for (final one in said)
            ValueListenableBuilder(
              valueListenable: one,
              builder: (_, value, _) => Text("$value"),
            ),
        ],
      ),
    ),
  );
  var frames = 0;
  for (var at = 0; at < 1000; at += 5) {
    for (final (index, one) in said.indexed) {
      if ((at + index * 10) % every.inMilliseconds == 0) {
        one.value++;
      }
    }
    await tester.binding.delayed(const Duration(milliseconds: 5));
    if (tester.binding.hasScheduledFrame) {
      await tester.pump();
      frames++;
    }
  }
  // What is still on its way is drawn too.
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 1));
  expect(find.text("${said.first.value}"), findsWidgets);
  return frames;
}

void main() {
  _Binding();
  const every = Duration(milliseconds: 50);

  _test("what changes by itself is drawn together, on one beat", (
    tester,
  ) async {
    // Three times twenty changes, each at a time of its own.
    expect(await _frames(tester, every), inInclusiveRange(15, 18));
  });

  _test("nothing waits after a touch or a key", (tester) async {
    final waits = ValueNotifier(0);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: ValueListenableBuilder(
          valueListenable: waits,
          builder: (_, value, _) => Text("$value"),
        ),
      ),
    );
    Future<void> settle() => tester.pump(const Duration(seconds: 1));
    await settle();
    waits.value++;
    expect(tester.binding.hasScheduledFrame, isFalse);
    await settle();
    tester.binding.handlePointerEvent(const PointerHoverEvent());
    waits.value++;
    expect(tester.binding.hasScheduledFrame, isTrue);
    await settle();
    // Each test begins without the handlers of before.
    HardwareKeyboard.instance.addHandler((tester.binding as _Binding).keyed);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
    waits.value++;
    expect(tester.binding.hasScheduledFrame, isTrue);
    await settle();
  });

  _test("what moves has every frame", (tester) async {
    await tester.pump(const Duration(seconds: 1));
    final moving = AnimationController(
      vsync: tester,
      duration: const Duration(seconds: 1),
    );
    moving.forward().ignore();
    for (var at = 0; at < 10; at++) {
      expect(tester.binding.hasScheduledFrame, isTrue);
      await tester.pump(const Duration(milliseconds: 8));
    }
    moving.dispose();
    await tester.pump(const Duration(seconds: 1));
  });
}
