import "dart:async";

import "package:desk/app/motion.dart";
import "package:desk/claude/widget/spinner.dart";
import "package:material_ui/material_ui.dart";

class Shimmer extends StatefulWidget {
  const Shimmer({
    required this.base,
    required this.highlight,
    required this.child,
    this.clock = DateTime.now,
    super.key,
  });

  final Color base;
  final Color highlight;
  final Widget child;

  /// The time that the sweep goes by.
  final DateTime Function() clock;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

/// The sweep moves about a letter at a time, with the steps of the spinner
/// beside it and by the same clock, so that all of them in all tabs are drawn
/// at once. Each frame draws the whole window anew: at the display's 120 a
/// second, or each in a time of its own, they were most of desk's work.
class _ShimmerState extends State<Shimmer> {
  late double _at;
  Timer? _next;

  @override
  void initState() {
    super.initState();
    _step();
  }

  void _step() {
    final now = Duration(microseconds: widget.clock().microsecondsSinceEpoch);
    final cycle = Motion.shimmer.duration.inMicroseconds;
    _at = (now.inMicroseconds % cycle) / cycle;
    _next = Timer(Spinner.nextStep(now) - now, () => setState(_step));
  }

  @override
  void dispose() {
    _next?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) => LinearGradient(
        colors: [widget.base, widget.highlight, widget.base],
        stops: const [0.4, 0.5, 0.6],
        transform: _Slide(_at),
      ).createShader(bounds),
      child: widget.child,
    ),
  );
}

class _Slide extends GradientTransform {
  const _Slide(this.at);

  final double at;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(bounds.width * (at * 2.4 - 1.2), 0, 0);
}
