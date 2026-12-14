import "package:desk/app/family.dart";
import "package:desk/app/tone.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:material_ui/material_ui.dart";

class DiffText extends StatelessWidget {
  const DiffText({required this.diff, super.key});

  final String diff;

  static const double inset = 10;

  @override
  Widget build(BuildContext context) {
    final lines = diff
        .split("\n")
        .where((line) => !line.startsWith("+++") && !line.startsWith("---"))
        .toIList();
    final text = TextSpan(
      style: TextStyle(
        fontFamily: Family.mono.name,
        fontSize: 11.5,
        height: 1.6,
      ),
      children: [
        for (final (at, line) in lines.indexed)
          TextSpan(
            text: at + 1 < lines.length ? "$line\n" : line,
            style: TextStyle(color: line.ink.$1),
          ),
      ],
    );
    return CustomPaint(
      painter: _Washes(lines: lines, text: text),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: inset),
        child: Text.rich(text),
      ),
    );
  }
}

extension on String {
  (Color, Color?) get ink => startsWith("+")
      ? (Tone.addedLine.color, Tone.addedWash.color)
      : (startsWith("-")
            ? (Tone.removedLine.color, Tone.removedWash.color)
            : (Tone.muted.color, null));
}

class _Washes extends CustomPainter {
  const _Washes({required this.lines, required this.text});

  final IList<String> lines;
  final TextSpan text;

  @override
  void paint(Canvas canvas, Size size) {
    if (lines.every((line) => line.ink.$2 == null)) {
      return;
    }
    final painter = TextPainter(text: text, textDirection: TextDirection.ltr)
      ..layout(maxWidth: size.width - DiffText.inset * 2);
    lines.indexed.fold(0, (start, entry) {
      final (_, line) = entry;
      final wash = line.ink.$2;
      if (wash != null) {
        final boxes = painter.getBoxesForSelection(
          TextSelection(baseOffset: start, extentOffset: start + line.length),
        );
        final caret = painter.getOffsetForCaret(
          TextPosition(offset: start),
          Rect.zero,
        );
        final top = boxes.isEmpty ? caret.dy : boxes.first.top;
        final bottom = boxes.isEmpty
            ? caret.dy + painter.preferredLineHeight
            : boxes.last.bottom;
        canvas.drawRect(
          Rect.fromLTRB(0, top, size.width, bottom),
          Paint()..color = wash,
        );
      }
      return start + line.length + 1;
    });
    painter.dispose();
  }

  @override
  bool shouldRepaint(_Washes oldDelegate) => oldDelegate.lines != lines;
}
