import "package:desk/app/motion.dart";
import "package:material_ui/material_ui.dart";

class Hover extends StatefulWidget {
  const Hover({required this.builder, super.key});

  final Widget Function(BuildContext context, bool hovered) builder;

  @override
  State<Hover> createState() => _HoverState();
}

class _HoverState extends State<Hover> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) => MouseRegion(
    onEnter: (_) => setState(() => _hovered = true),
    onExit: (_) => setState(() => _hovered = false),
    child: widget.builder(context, _hovered),
  );
}

class Reveal extends StatelessWidget {
  const Reveal({required this.shown, required this.child, super.key});

  final bool shown;
  final Widget child;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: !shown,
    child: AnimatedOpacity(
      opacity: shown ? 1 : 0,
      duration: Motion.hover.duration,
      curve: Motion.curve,
      child: child,
    ),
  );
}
