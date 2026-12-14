import "package:desk/app/scroll/smooth_position.dart";
import "package:material_ui/material_ui.dart";

class SmoothScrollController extends ScrollController {
  SmoothScrollController({this.sticks = false});

  final bool sticks;

  SmoothPosition? get smooth => switch (hasClients ? position : null) {
    final SmoothPosition position => position,
    _ => null,
  };

  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) => SmoothPosition(
    physics: physics,
    context: context,
    sticks: sticks,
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
  const SmoothScroll({required this.builder, this.sticks = false, super.key});

  final ScrollBuilder builder;
  final bool sticks;

  @override
  State<SmoothScroll> createState() => _SmoothScrollState();
}

class _SmoothScrollState extends State<SmoothScroll> {
  late final _controller = SmoothScrollController(sticks: widget.sticks);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _controller);
}
