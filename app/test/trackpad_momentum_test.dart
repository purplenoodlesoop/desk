import "package:desk/app/scroll/smooth_scroll.dart";
import "package:flutter/gestures.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";

class _List extends StatelessWidget {
  const _List({required this.controller});

  final ScrollController controller;

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: ListView.builder(
      controller: controller,
      itemCount: 400,
      itemExtent: 40,
      itemBuilder: (context, index) => Text("row $index"),
    ),
  );
}

class _Swipe {
  const _Swipe(this.tester);

  final WidgetTester tester;

  Future<double> glideAfterRelease(ScrollController controller) async {
    await tester.pumpWidget(_List(controller: controller));
    final pointer = TestPointer(1, PointerDeviceKind.trackpad);
    const at = Offset(200, 300);
    await tester.sendEventToBinding(pointer.panZoomStart(at));
    for (var i = 1; i <= 12; i++) {
      await tester.pump(const Duration(milliseconds: 8));
      await tester.sendEventToBinding(
        pointer.panZoomUpdate(
          at,
          pan: Offset(0, -20.0 * i),
          timeStamp: Duration(milliseconds: 8 * i),
        ),
      );
    }
    await tester.pump(const Duration(milliseconds: 8));
    await tester.sendEventToBinding(
      pointer.panZoomEnd(timeStamp: const Duration(milliseconds: 104)),
    );
    await tester.pump(const Duration(milliseconds: 16));
    final released = controller.offset;
    await tester.pump(const Duration(milliseconds: 400));
    return controller.offset - released;
  }
}

void main() {
  testWidgets(
    "a trackpad swipe keeps gliding after release",
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
    (tester) async {
      final swipe = _Swipe(tester);
      final stock = await swipe.glideAfterRelease(ScrollController());
      final smooth = await swipe.glideAfterRelease(SmoothScrollController());
      expect(stock, greaterThan(50));
      expect(smooth, greaterThan(stock * 0.5));
    },
  );
}
