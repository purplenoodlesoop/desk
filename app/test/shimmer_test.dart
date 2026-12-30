import "package:desk/claude/widget/shimmer.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";

final class _Counting extends CustomPainter {
  var _paints = 0;

  @override
  void paint(Canvas canvas, Size size) => _paints++;

  @override
  bool shouldRepaint(_Counting old) => false;
}

void main() {
  testWidgets("a shimmer redraws what it covers with the steps of the spinner, "
      "not once per display frame", (tester) async {
    final counting = _Counting();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Shimmer(
          base: const Color(0xFF808080),
          highlight: const Color(0xFFFFFFFF),
          clock: tester.binding.clock.now,
          child: CustomPaint(painter: counting, size: const Size(80, 16)),
        ),
      ),
    );
    counting._paints = 0;
    for (var at = 0; at < 120; at++) {
      await tester.pump(const Duration(microseconds: 8333));
    }
    expect(counting._paints, inInclusiveRange(8, 9));
  });
}
