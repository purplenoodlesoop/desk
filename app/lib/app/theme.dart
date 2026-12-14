import "package:desk/app/family.dart";
import "package:desk/app/tone.dart";
import "package:gpt_markdown/gpt_markdown.dart";
import "package:material_ui/material_ui.dart";

extension DeskTheme on Brightness {
  ThemeData get desk {
    final scheme = ColorScheme.dark(
      primary: Tone.accent.color,
      onPrimary: Tone.bright.color,
      secondary: Tone.accent.color,
      surface: Tone.panel.color,
      onSurface: Tone.text.color,
      onSurfaceVariant: Tone.muted.color,
      outline: Tone.edge.color,
      error: Tone.red.color,
    );
    final text = Typography.material2021(platform: TargetPlatform.macOS).white
        .apply(
          fontFamily: Family.inter.name,
          fontFamilyFallback: [Family.symbols.name],
          bodyColor: Tone.text.color,
          displayColor: Tone.text.color,
        );
    return ThemeData(
      brightness: Brightness.dark,
      colorScheme: scheme,
      fontFamily: Family.inter.name,
      textTheme: text,
      scaffoldBackgroundColor: Tone.ground.color,
      canvasColor: Tone.ground.color,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      hoverColor: Tone.bright.color.withValues(alpha: 0.04),
      focusColor: Colors.transparent,
      dividerColor: Colors.transparent,
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: Tone.accent.color,
        selectionColor: Tone.accent.color.withValues(alpha: 0.35),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStatePropertyAll(Tone.pill.color),
        thickness: const WidgetStatePropertyAll(6),
        radius: const Radius.circular(3),
      ),
      menuTheme: MenuThemeData(
        style: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(Tone.well.color),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          elevation: const WidgetStatePropertyAll(0),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(9),
              side: BorderSide(color: Tone.rule.color),
            ),
          ),
          padding: const WidgetStatePropertyAll(EdgeInsets.all(4)),
        ),
      ),
      menuButtonTheme: MenuButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStatePropertyAll(Tone.text.color),
          overlayColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.pressed)
                ? Tone.bright.color.withValues(alpha: 0.1)
                : (states.contains(WidgetState.hovered) ||
                          states.contains(WidgetState.focused)
                      ? Tone.bright.color.withValues(alpha: 0.06)
                      : null),
          ),
          mouseCursor: const WidgetStatePropertyAll(SystemMouseCursors.click),
          textStyle: WidgetStatePropertyAll(
            TextStyle(fontFamily: Family.inter.name, fontSize: 12.5),
          ),
          minimumSize: const WidgetStatePropertyAll(Size(0, 30)),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 10),
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: Tone.well.color,
          borderRadius: BorderRadius.circular(6),
        ),
        textStyle: TextStyle(fontSize: 11.5, color: Tone.soft.color),
      ),
      extensions: [
        GptMarkdownThemeData(
          brightness: Brightness.dark,
          h1: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            height: 1.4,
          ),
          h2: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w600,
            height: 1.4,
          ),
          h3: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
            height: 1.4,
          ),
          h4: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            height: 1.4,
          ),
          h5: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            height: 1.4,
          ),
          h6: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            height: 1.4,
          ),
          hrLineThickness: 0,
          hrLineColor: Colors.transparent,
          linkColor: Tone.accent.color,
          linkHoverColor: const Color(0xFFD4A8FF),
          autoAddDividerLineAfterH1: false,
          highlightColor: Tone.box.color,
        ),
      ],
    );
  }
}
