import "package:desk/app/tone.dart";
import "package:desk/claude/widget/code_block.dart";
import "package:desk/claude/widget/items.dart";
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

  test("Kelp has the colours of any other language, and effects stand out", () {
    const code = r'''
/// The owner's yes.
opaque type Yes(Item item)

Verdict check[Model, Memory](Int count) {
  if count == 10_080 { "${name(count)} left" |> done } else { abort None }
}''';
    final inks = <String, Color?>{};
    final span = coloured(code, "kelp")
      ..visitChildren((span) {
        if (span is TextSpan && span.text != null) {
          inks[span.text!] = span.style?.color;
        }
        return true;
      });
    expect(span.toPlainText(), code);
    for (final (text, tone) in [
      ("/// The owner's yes.", Tone.muted),
      ("opaque", Tone.codeKeyword),
      ("if", Tone.codeKeyword),
      ("abort", Tone.codeKeyword),
      ("Yes", Tone.codeType),
      ("None", Tone.codeVariant),
      ("Memory", Tone.codeEffect),
      ("check", Tone.codeName),
      ("name", Tone.codeName),
      ("count", Tone.codeParameter),
      ("10_080", Tone.codeValue),
      (' left"', Tone.codeString),
    ]) {
      expect(inks[text], tone.color, reason: text);
    }
  });

  testWidgets("inline code of an answer has the colours of its Kelp blocks, "
      "and other inline code stays as it is", (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Prose(
            text:
                "Use `Orders.save` and `Fail<String>`, run `git push`:\n\n"
                "```kelp\neffect Orders {\n  save(Order order)\n}\n```\n",
          ),
        ),
      ),
    );
    final inks = <String, Color?>{};
    for (final text in tester.widgetList<RichText>(
      find.bySubtype<RichText>(),
    )) {
      text.text.visitChildren((span) {
        if (span is TextSpan && span.text != null) {
          inks[span.text!] = span.style?.color;
        }
        return true;
      });
    }
    expect(inks["Orders"], Tone.codeEffect.color);
    expect(inks["Fail"], Tone.codeEffect.color);
    expect(inks["String"], Tone.codeType.color);
    expect(inks.keys, contains("git push"));
  });
}
