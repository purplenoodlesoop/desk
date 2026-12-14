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

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final _sweep = AnimationController(
    vsync: this,
    duration: Motion.shimmer.duration,
  )..repeat();

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: AnimatedBuilder(
      animation: _sweep,
      child: widget.child,
      builder: (context, child) => ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (bounds) => LinearGradient(
          colors: [widget.base, widget.highlight, widget.base],
          stops: const [0.4, 0.5, 0.6],
          transform: _Slide(_sweep.value),
        ).createShader(bounds),
        child: child,
      ),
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
