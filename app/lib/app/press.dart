import "dart:async";

import "package:desk/app/motion.dart";
import "package:desk/app/tone.dart";
import "package:material_ui/material_ui.dart";

class Press extends StatefulWidget {
  const Press({
    required this.child,
    this.onTap,
    this.onSecondaryTapDown,
    this.decoration = const BoxDecoration(),
    this.hovered,
    this.foreground,
    this.cursor = SystemMouseCursors.click,
    super.key,
  });

  final Widget child;
  final VoidCallback? onTap;
  final GestureTapDownCallback? onSecondaryTapDown;
  final BoxDecoration decoration;
  final BoxDecoration? hovered;
  final BoxDecoration? foreground;
  final MouseCursor cursor;

  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> {
  var _hovered = false;
  var _pressed = false;
  var _downAt = DateTime(0);
  Timer? _release;

  void _down(TapDownDetails _) {
    _release?.cancel();
    _downAt = DateTime.now();
    setState(() => _pressed = true);
  }

  void _up() {
    final held = DateTime.now().difference(_downAt);
    _release?.cancel();
    _release = Timer(Motion.press.duration - held, () {
      if (mounted) {
        setState(() => _pressed = false);
      }
    });
  }

  @override
  void dispose() {
    _release?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final decoration = _hovered
        ? (widget.hovered ?? widget.decoration.lifted)
        : widget.decoration;
    return MouseRegion(
      cursor: widget.onTap == null ? MouseCursor.defer : widget.cursor,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onTapDown: widget.onTap == null ? null : _down,
        onTapUp: widget.onTap == null ? null : (_) => _up(),
        onTapCancel: widget.onTap == null ? null : _up,
        onSecondaryTapDown: widget.onSecondaryTapDown,
        child: AnimatedScale(
          scale: _pressed ? Motion.pressedScale : 1,
          duration: _pressed ? Motion.press.duration : Motion.hover.duration,
          curve: Motion.curve,
          child: AnimatedContainer(
            duration: Motion.hover.duration,
            curve: Motion.curve,
            decoration: decoration,
            foregroundDecoration: widget.foreground,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

extension Lift on BoxDecoration {
  BoxDecoration get lifted {
    final color = this.color;
    return copyWith(
      color: color == null || color.a == 0
          ? Tone.bright.color.withValues(alpha: 0.05)
          : Color.lerp(color, Tone.bright.color, 0.06),
    );
  }
}
