import "dart:async";

import "package:desk/app/family.dart";
import "package:desk/app/motion.dart";
import "package:desk/app/press.dart";
import "package:desk/app/tone.dart";
import "package:desk/keyboard/store/overlays.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:gpt_markdown/gpt_markdown.dart";
import "package:material_ui/material_ui.dart";

class UserLine extends StatelessWidget {
  const UserLine({required this.text, required this.images, super.key});

  final String text;
  final int images;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      style: TextStyle(fontSize: 13.5, height: 1.6, color: Tone.muted.color),
      children: [
        TextSpan(
          text: "› ",
          style: TextStyle(color: Tone.accent.color),
        ),
        TextSpan(text: text),
        if (images > 0)
          TextSpan(
            text: images == 1 ? "  · 1 image" : "  · $images images",
            style: TextStyle(color: Tone.quiet.color, fontSize: 12),
          ),
      ],
    ),
  );
}

class Prose extends StatefulWidget {
  const Prose({required this.text, this.color, super.key});

  final String text;
  final Color? color;

  @override
  State<Prose> createState() => _ProseState();
}

class _ProseState extends State<Prose> {
  (String, Color?, Widget)? _parsed;

  @override
  Widget build(BuildContext context) {
    final parsed = _parsed;
    if (parsed != null &&
        parsed.$1 == widget.text &&
        parsed.$2 == widget.color) {
      return parsed.$3;
    }
    final markdown = GptMarkdown(
      widget.text,
      style: TextStyle(
        fontSize: 13.5,
        height: 1.6,
        color: widget.color ?? Tone.text.color,
      ),
      codeBuilder: (context, name, code, closed) => CodeBlock(code: code),
    );
    _parsed = (widget.text, widget.color, markdown);
    return markdown;
  }
}

class CodeBlock extends StatelessWidget {
  const CodeBlock({required this.code, super.key});

  final String code;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.symmetric(vertical: 4),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    decoration: BoxDecoration(
      color: Tone.box.color,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      code,
      style: TextStyle(
        fontFamily: Family.mono.name,
        fontSize: 12,
        height: 1.6,
        color: Tone.soft.color,
      ),
    ),
  );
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
