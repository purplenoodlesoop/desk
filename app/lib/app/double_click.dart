import "package:flutter/gestures.dart";
import "package:material_ui/material_ui.dart";

/// Tells a second click soon after the first, in the same place, and leaves
/// both clicks to whatever is around it. A double-tap recognizer would hold
/// every single click back until it knows no second one follows.
class DoubleClick extends StatefulWidget {
  const DoubleClick({
    required this.onDoubleClick,
    required this.child,
    super.key,
  });

  final VoidCallback onDoubleClick;
  final Widget child;

  static const within = Duration(milliseconds: 500);

  @override
  State<DoubleClick> createState() => _DoubleClickState();
}

class _DoubleClickState extends State<DoubleClick> {
  PointerDownEvent? _first;
  PointerDownEvent? _second;

  void _down(PointerDownEvent event) {
    final first = _first;
    final second =
        event.buttons == kPrimaryButton &&
        first != null &&
        event.timeStamp - first.timeStamp <= DoubleClick.within &&
        (event.position - first.position).distance <= kTouchSlop;
    _second = second ? event : null;
    _first = second || event.buttons != kPrimaryButton ? null : event;
  }

  /// A second press let go where it began; one dragged away is a drag.
  void _up(PointerUpEvent event) {
    final second = _second;
    _second = null;
    if (second != null &&
        mounted &&
        (event.position - second.position).distance <= kTouchSlop) {
      widget.onDoubleClick();
    }
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: _down,
    onPointerUp: _up,
    child: widget.child,
  );
}
