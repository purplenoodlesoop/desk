import "package:desk/app/appearance.dart";
import "package:desk/app/family.dart";
import "package:desk/app/router.dart";
import "package:desk/app/theme.dart";
import "package:desk/app/tone.dart";
import "package:desk/keyboard/widget/keys.dart";
import "package:desk/machine/widget/machine_set.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

class DeskApp extends StatefulWidget {
  const DeskApp({super.key});

  @override
  State<DeskApp> createState() => _DeskAppState();
}

class _DeskAppState extends State<DeskApp> {
  Brightness? _look;
  AppRouter? _router;

  @override
  Widget build(BuildContext context) {
    // desk follows the macOS appearance unless a look is chosen. Colours are
    // read from Tone where they are used, so a new look mounts every screen
    // again: a new key alone is not enough, since the router's navigator
    // keeps its screens under a global key and would carry them over, half
    // in the old colours. A new router has a new navigator.
    final brightness = context
        .state(appearance)
        .brightness(MediaQuery.platformBrightnessOf(context));
    Tone.brightness = brightness;
    if (brightness != _look || _router == null) {
      _look = brightness;
      _router = AppRouter();
    }
    return KeyedSubtree(
      key: ValueKey(brightness),
      child: MaterialApp.router(
        title: "desk",
        debugShowCheckedModeBanner: false,
        theme: brightness.desk,
        themeMode: ThemeMode.light,
        routerConfig: _router!.config(),
        // Shortcuts sit above the navigator, so they work wherever the
        // keyboard is, even when it rests on no field at all.
        builder: (context, child) => Machines(
          child: Keys(
            child: Material(
              color: Tone.ground.color,
              textStyle: TextStyle(
                fontFamily: Family.inter.name,
                fontFamilyFallback: [Family.symbols.name],
                fontSize: 13,
                color: Tone.text.color,
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
