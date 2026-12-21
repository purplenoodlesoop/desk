import "dart:async";

import "package:desk/app/motion.dart";
import "package:material_ui/material_ui.dart";

class Shimmer extends StatefulWidget {
  const Shimmer({
    required this.base,
    required this.highlight,
    required this.child,
    super.key,
  });

  final Color base;
  final Color highlight;
  final Widget child;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

/// The sweep moves in steps a timer sets, never with the display: at the
/// display's 120 frames a second, each working tab redrew its status text
/// every frame, most of desk's work while Claude worked. Twenty steps a
/// second look the same. Every shimmer reads one clock, so they move together.
class _ShimmerState extends State<Shimmer> {
  static const step = Duration(milliseconds: 50);

  late double _at = _now();
  Timer? _next;

  static double _now() {
    final cycle = Motion.shimmer.duration.inMicroseconds;
    return (DateTime.now().microsecondsSinceEpoch % cycle) / cycle;
  }

  @override
  void initState() {
    super.initState();
    _next = Timer.periodic(step, (_) => setState(() => _at = _now()));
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
