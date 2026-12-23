import "dart:async";

import "package:desk/app/family.dart";
import "package:desk/app/motion.dart";
import "package:desk/app/press.dart";
import "package:desk/app/tone.dart";
import "package:desk/claude/kelp/names.dart";
import "package:desk/claude/kelp/pieces.dart";
import "package:desk/claude/widget/code_block.dart";
import "package:desk/claude/widget/kelp_code.dart";
import "package:desk/keyboard/store/overlays.dart";
import "package:flutter/foundation.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:gpt_markdown/gpt_markdown.dart";
import "package:material_ui/material_ui.dart";
import "package:url_launcher/url_launcher.dart";

class Prose extends StatefulWidget {
  const Prose({required this.text, this.color, super.key});

  final String text;
  final Color? color;

  @override
  State<Prose> createState() => _ProseState();
}

class _ProseState extends State<Prose> {
  (String, Color?, Widget)? _parsed;
  var _blocks = const <String>[];
  Names? _names;

  /// What the Kelp blocks of the text tell of names: its inline code and the
  /// other blocks are read with them. An answer that grows after a block keeps
  /// them, and the block its colours.
  Names? _told() {
    final blocks = kelpBlocks(widget.text);
    if (!listEquals(blocks, _blocks)) {
      _blocks = blocks;
      _names = blocks.isEmpty ? null : kelpNames(blocks);
    }
    return _names;
  }

  @override
  Widget build(BuildContext context) {
    final parsed = _parsed;
    if (parsed != null &&
        parsed.$1 == widget.text &&
        parsed.$2 == widget.color) {
      return parsed.$3;
    }
    final names = _told();
    final markdown = GptMarkdown(
      widget.text,
      style: TextStyle(
        fontSize: 13.5,
        height: 1.6,
        color: widget.color ?? Tone.text.color,
      ),
      codeBuilder: (context, name, code, closed) =>
          CodeBlock(code: code, language: name, around: names),
      inlineCodeBuilder: (context, code, style, codeStyle) =>
          names != null && isKelp(code, names)
          ? CodeTextSpan.revealing(
              codeStyle: codeStyle,
              style: style,
              children: kelpSpans(code, around: names),
            )
          : CodeTextSpan(text: code, codeStyle: codeStyle, style: style),
      onLinkTap: (url, _) => unawaited(openLink(url)),
    );
    // Replies are selectable: the text cursor shows over them, and links
    // inside keep their own pointer.
    final shown = MouseRegion(cursor: SystemMouseCursors.text, child: markdown);
    _parsed = (widget.text, widget.color, shown);
    return shown;
  }
}

/// Opens a link from a reply in the default browser or mail app. Links
/// without a scheme (a relative path in a reply) have nowhere to go and are
/// left alone.
Future<void> openLink(String url) async {
  final uri = Uri.tryParse(url);
  if (uri != null && uri.hasScheme) {
    await launchUrl(uri);
  }
}

class Folded extends StatelessWidget {
  const Folded({
    required this.foldKey,
    required this.label,
    required this.child,
    this.mono = false,
    super.key,
  });

  final String foldKey;
  final String label;
  final Widget child;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final open = context.state(expanded).contains(foldKey);
    final color = mono ? Tone.muted.color : Tone.quiet.color;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Press(
          onTap: () => unawaited(context.fire(expandToggled, foldKey)),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(5)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                Chevron(open: open, color: color),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: mono ? Family.mono.name : null,
                      fontSize: 12,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        AnimatedSize(
          duration: Motion.fold.duration,
          curve: Motion.curve,
          alignment: Alignment.topLeft,
          child: open
              ? Padding(
                  padding: const EdgeInsets.only(left: 18, top: 6),
                  child: child,
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

class Chevron extends StatelessWidget {
  const Chevron({required this.open, required this.color, super.key});

  final bool open;
  final Color color;

  @override
  Widget build(BuildContext context) => AnimatedRotation(
    turns: open ? 0.25 : 0,
    duration: Motion.fold.duration,
    curve: Motion.curve,
    child: Text("▸", style: TextStyle(fontSize: 11, color: color, height: 1)),
  );
}

/// How long a finished turn worked: "Worked 42s", "Worked 3m 12s",
/// "Worked 1h 4m".
String worked(Duration took) {
  final hours = took.inHours;
  final minutes = took.inMinutes % 60;
  final seconds = took.inSeconds % 60;
  return switch (took) {
    _ when hours > 0 => "Worked ${hours}h ${minutes}m",
    _ when took.inMinutes > 0 => "Worked ${minutes}m ${seconds}s",
    _ => "Worked ${took.inSeconds < 1 ? 1 : seconds}s",
  };
}

class NoteLine extends StatelessWidget {
  const NoteLine({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: TextStyle(fontSize: 12, color: Tone.quiet.color));
}

class Cursor extends StatelessWidget {
  const Cursor({super.key});

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: SizedBox(
      width: 7,
      height: 15,
      child: ColoredBox(color: Tone.accent.color),
    ),
  );
}
