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
  late String _frame;
  Timer? _next;

  // The glyph shown and the time of its next turn come from one reading of
  // the clock: read twice, a step could pass between, and the next glyph
  // could be the one already shown.
  @override
  void initState() {
    super.initState();
    final now = Spinner._clock;
    _frame = Spinner.frameAt(now);
    _schedule(now);
  }

  void _schedule(Duration now) {
    final step = Spinner.nextStep(now);
    _next = Timer(step - now, () {
      setState(() => _frame = Spinner.frameAt(step));
      _schedule(Spinner._clock);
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
