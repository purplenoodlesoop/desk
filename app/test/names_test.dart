import "package:desk/app/emoji.dart";
import "package:desk/app/when.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";

void main() {
  test("a symbol written as emoji is drawn in colour, the rest as it was", () {
    for (final name in [
      "✡️ hebrew",
      "🇬🇪 mi-vetting",
      "a ✡️ b ✡️",
      "plain ✳",
    ]) {
      final span = emojiSpan(name);
      expect(span.toPlainText(), name);
      final coloured = <String>[];
      span.visitChildren((child) {
        if (child is TextSpan &&
            child.style?.fontFamily == "Apple Color Emoji") {
          coloured.add(child.text ?? "");
        }
        return true;
      });
      expect(coloured.every((text) => text.endsWith("\u{FE0F}")), isTrue);
      expect(coloured.length, "\u{FE0F}".allMatches(name).length, reason: name);
    }
  });

  test("a message's time: the clock today, the weekday this week, "
      "the date before", () {
    final now = DateTime(2026, 12, 21, 9);
    expect(DateTime(2026, 12, 21, 8, 5).sent(now), "08:05");
    expect(DateTime(2026, 12, 19, 22, 30).sent(now), "Sat 22:30");
    expect(DateTime(2026, 12, 1, 7).sent(now), "1 Dec, 07:00");
    expect(DateTime(2025, 12, 1, 7).sent(now), "1 Dec 2025, 07:00");
  });
}
