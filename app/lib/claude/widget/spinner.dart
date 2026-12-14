import "package:desk/app/motion.dart";
import "package:desk/app/symbol_glyph.dart";
import "package:flutter/scheduler.dart";
import "package:material_ui/material_ui.dart";

class Spinner extends StatefulWidget {
  const Spinner({required this.color, this.size = 13, super.key});

  final Color color;
  final double size;

  static const frames = ["·", "✢", "✳", "✶", "✻", "✽"];

  static String frameAt(Duration elapsed) {
    final cycle = frames.length * 2 - 2;
    final step = elapsed.inMilliseconds ~/ Motion.frame.duration.inMilliseconds;
    final at = step % cycle;
    return frames[at < frames.length ? at : cycle - at];
  }

  @override
  State<Spinner> createState() => _SpinnerState();
}

class _SpinnerState extends State<Spinner> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  String _frame = Spinner.frames.first;

  @override
  void initState() {
    super.initState();
    _ticker.start();
  }

  void _tick(Duration _) {
    final frame = Spinner.frameAt(
      Duration(milliseconds: DateTime.now().millisecondsSinceEpoch),
    );
    if (frame != _frame) {
      setState(() => _frame = frame);
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: SymbolGlyph(_frame, color: widget.color, size: widget.size),
  );
}
