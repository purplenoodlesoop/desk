import "package:desk/app/scroll/pan_resampling.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";

class _Binding extends AutomatedTestWidgetsFlutterBinding with FrameKeepAlive {}

void main() {
  _Binding();

  testWidgets(
    "after a frame is asked for, frames keep coming for about a second, "
    "then stop",
    (tester) async {
      await tester.pumpWidget(const SizedBox());
      tester.binding.scheduleFrame();
      var frames = 0;
      while (tester.binding.hasScheduledFrame && frames < 1000) {
        await tester.pump(const Duration(microseconds: 8333));
        frames++;
      }
      expect(
        frames,
        inInclusiveRange(FrameKeepAlive.ticks, FrameKeepAlive.ticks + 2),
      );
      expect(tester.binding.hasScheduledFrame, isFalse);
    },
  );
}
