import "package:desk/claude/widget/items.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";

void main() {
  testWidgets("a link in a reply opens when clicked", (tester) async {
    final opened = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel("plugins.flutter.io/url_launcher"),
      (call) async {
        opened.add((call.arguments as Map)["url"]);
        return true;
      },
    );
    await tester.pumpWidget(
      const MaterialApp(
        home: Material(
          child: Prose(
            text: "See [the issue](https://example.com/1) or https://example.com/2",
          ),
        ),
      ),
    );
    await tester.tapOnText(find.textRange.ofSubstring("the issue"));
    await tester.tapOnText(find.textRange.ofSubstring("https://example.com/2"));
    expect(opened, ["https://example.com/1", "https://example.com/2"]);
  });
}
