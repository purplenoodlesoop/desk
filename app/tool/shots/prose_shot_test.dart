import "dart:io";
import "dart:ui" as ui;

import "package:desk/app/theme.dart";
import "package:desk/app/tone.dart";
import "package:desk/claude/widget/items.dart";
import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";

const sample =
    """
## Where the stutter came from

The engine's hidden `NSTextView` becomes **first responder** while a field has focus, and AppKit animates its *own* caret in it. Two things made it hard to see:

- AppKit adds the indicator **lazily**, after focus
- it sets `displayMode` again on every focus change
- desk's own numbers looked perfect: 120 frames a second

1. Search the issue tracker first
2. Prove the hook ran in the live app
3. Remove what didn't help

| Build | Indicator | Full screen | Result |
|---|---|---|---|
| 2ac87e4 | hidden once | yes | still stutters |
| ad11b70 | always hidden | yes | smooth |
| e05e338 | always hidden | no | smooth, logs removed |

| Problem | Cause | Fix |
|---|---|---|
| Copying through Claude garbles non-English text | deskd runs under launchd, which sets no locale, so every child ran in the C locale and pbcopy read UTF-8 as Mac Roman | deskd gives everything it starts LANG=en_US.UTF-8 unless a locale is already set |
| Some tabs show only "MCP 4 · idle" | the model was only learned from a turn's first message | deskd asks Claude Code for the model and context as soon as a tab opens |

> AppKit sets the display mode itself whenever focus changes.

```swift
// AppKit resets the mode on focus
indicator.displayMode = .hidden
```

```ts
export const lift = (usage: Usage, now: Date): Usage => ({
  ...usage, // the rest stays
  limit: 100,
  label: `Weekly ${"limit"}`,
});
```

```nix
{ pkgs, ... }: { services.desk.enable = true; }
```

```
a block without a language
```

See [the issue](https://github.com/flutter/flutter/issues/197440) for the full report.
""";

void main() {
  testWidgets("prose", (tester) async {
    for (final (family, files) in [
      (
        "Inter",
        ["Inter-Regular.ttf", "Inter-Medium.ttf", "Inter-SemiBold.ttf"],
      ),
      (
        "FiraCode Nerd Font Mono",
        ["FiraCodeNerdFontMono-Regular.ttf", "FiraCodeNerdFontMono-Medium.ttf"],
      ),
      ("Noto Sans Symbols 2", ["NotoSansSymbols2-Regular.otf"]),
    ]) {
      final loader = FontLoader(family);
      for (final file in files) {
        final bytes = File("assets/fonts/$file").readAsBytesSync();
        loader.addFont(Future.value(ByteData.sublistView(bytes)));
      }
      await loader.load();
    }
    for (final brightness in Brightness.values) {
      Tone.brightness = brightness;
      tester.view
        ..physicalSize = const Size(760 * 2, 1150 * 2)
        ..devicePixelRatio = 2;
      final key = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: brightness.desk,
            home: Material(
              child: Container(
                color: Tone.card.color,
                padding: const EdgeInsets.all(24),
                alignment: Alignment.topLeft,
                child: const Prose(text: sample),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2);
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        File(
          "${Platform.environment["DESK_SHOTS"] ?? "/tmp"}/prose-${brightness.name}.png",
        ).writeAsBytesSync(png!.buffer.asUint8List());
      });
    }
    Tone.brightness = Brightness.dark;
  });
}
