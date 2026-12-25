import "package:desk/app/motion.dart";
import "package:desk/app/symbol_glyph.dart";
import "package:desk/claude/widget/spinner.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";

void main() {
  testWidgets("a spinner asks for a frame only when its glyph turns", (
    tester,
  ) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: Spinner(
            color: const Color(0xFFFFFFFF),
            clock: tester.binding.clock.now,
          ),
        ),
      ),
    );
    String glyph() => tester.widget<SymbolGlyph>(find.byType(SymbolGlyph)).char;
    final first = glyph();
    expect(tester.binding.hasScheduledFrame, isFalse);

    await tester.pump(Motion.frame.duration);
    expect(glyph(), isNot(first));
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
