import "package:desk/claude/widget/code_block.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";

Set<Color> _colours(InlineSpan root) {
  final colours = <Color>{};
  root.visitChildren((span) {
    final color = span.style?.color;
    if (color != null) {
      colours.add(color);
    }
    return true;
  });
  return colours;
}

void main() {
  test("code in a known language is coloured and keeps every character; "
      "in an unknown one it stays plain", () {
    for (final (language, code) in [
      ("dart", "// Why\nfinal limit = 100;\nprint('used \$limit %');"),
      ("ts", r"export const lift = (now: Date) => `at ${now}`;"),
      ("sh", 'for f in *.nix; do echo "\$f" # each\ndone'),
      ("hs", 'main :: IO ()\nmain = putStrLn "desk" -- done'),
      ("json", '{"limit": 1, "known": true}'),
      ("diff", "-old\n+new\n same"),
    ]) {
      final span = coloured(code, language);
      expect(span.toPlainText(), code, reason: language);
      expect(_colours(span).length, greaterThan(1), reason: language);
    }
    for (final language in ["", "no-such-language"]) {
      final span = coloured("if (x) { return 1; }", language);
      expect(span.toPlainText(), "if (x) { return 1; }");
      expect(_colours(span), isEmpty);
    }
  });
}
