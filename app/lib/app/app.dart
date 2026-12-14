import "package:caffeine/caffeine.dart";
import "package:desk/app/family.dart";
import "package:desk/app/router.dart";
import "package:desk/app/theme.dart";
import "package:desk/app/tone.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

final router = Store<AppRouter>.accum((_) => AppRouter(), debugLabel: "router");

class DeskApp extends StatelessWidget {
  const DeskApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: "desk",
    debugShowCheckedModeBanner: false,
    theme: Brightness.dark.desk,
    darkTheme: Brightness.dark.desk,
    themeMode: ThemeMode.dark,
    routerConfig: context.state(router, listen: false).config(),
    builder: (context, child) => Material(
      color: Tone.ground.color,
      textStyle: TextStyle(
        fontFamily: Family.inter.name,
        fontFamilyFallback: [Family.symbols.name],
        fontSize: 13,
        color: Tone.text.color,
      ),
      child: child,
    ),
  );
}
