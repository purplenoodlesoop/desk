import "package:desk/app/scroll/wheel_position.dart";
import "package:material_ui/material_ui.dart";

class SmoothScrollController extends ScrollController {
  SmoothScrollController({this.opensAtEnd = false})
    : super(keepScrollOffset: !opensAtEnd);

  final bool opensAtEnd;

  /// See [WheelPosition.takeShift].
  double Function(double pixels)? takeShift;

  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) => WheelPosition(
    physics: physics,
    context: context,
    opensAtEnd: opensAtEnd,
    takeShift: (pixels) => takeShift?.call(pixels) ?? 0,
    initialPixels: initialScrollOffset,
    keepScrollOffset: keepScrollOffset,
    oldPosition: oldPosition,
    debugLabel: debugLabel,
  );
}

typedef ScrollBuilder = Widget Function(
  BuildContext context,
  ScrollController controller,
);

class SmoothScroll extends StatefulWidget {
  const SmoothScroll({required this.builder, super.key});

  final ScrollBuilder builder;

  @override
  State<SmoothScroll> createState() => _SmoothScrollState();
}

class _SmoothScrollState extends State<SmoothScroll> {
  final _controller = SmoothScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _controller);
}
