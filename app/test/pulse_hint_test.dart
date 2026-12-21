import "package:desk/claude/model/pulse.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/keyboard/model/key_hints.dart";
import "package:flutter_test/flutter_test.dart";

void main() {
  test(
    "a running turn's line names the Esc key only where keys are hinted",
    () {
      final now = DateTime(2026, 12, 21, 20);
      final liveness = Liveness();
      addTearDown(KeyHints.show);
      KeyHints.show();
      expect(liveness.meta(now), contains("esc to interrupt"));
      KeyHints.hide();
      expect(liveness.meta(now), isNot(contains("esc")));
    },
  );
}
