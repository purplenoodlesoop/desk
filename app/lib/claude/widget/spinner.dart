import "dart:async";

import "package:desk/app/motion.dart";
import "package:desk/app/symbol_glyph.dart";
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

  static Duration get _clock =>
      Duration(microseconds: DateTime.now().microsecondsSinceEpoch);

  static Duration nextStep(Duration elapsed) {
    final step = Motion.frame.duration.inMicroseconds;
    return Duration(microseconds: (elapsed.inMicroseconds ~/ step + 1) * step);
  }

  @override
  State<Spinner> createState() => _SpinnerState();
}

class _SpinnerState extends State<Spinner> {
  String _frame = Spinner.frameAt(Spinner._clock);
  Timer? _next;

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  void _schedule() {
    final now = Spinner._clock;
    final step = Spinner.nextStep(now);
    _next = Timer(step - now, () {
      setState(() => _frame = Spinner.frameAt(step));
      _schedule();
    });
  }

  @override
  void dispose() {
    _next?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: SymbolGlyph(_frame, color: widget.color, size: widget.size),
  );
}
