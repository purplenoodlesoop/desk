import "dart:async";

import "package:desk/app/motion.dart";
import "package:desk/app/tone.dart";
import "package:desk/workspace/model/sidebar_drag.dart";
import "package:desk/workspace/store/sidebar_drag.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

class SidebarEdge extends StatefulWidget {
  const SidebarEdge({required this.left, super.key});

  final double left;

  static const width = 14.0;

  @override
  State<SidebarEdge> createState() => _SidebarEdgeState();
}

class _SidebarEdgeState extends State<SidebarEdge> {
  var _hovered = false;

  void _drag(DragUpdateDetails details) => unawaited(
    context.fire(sidebarDragged, details.globalPosition.dx - widget.left),
  );

  @override
  Widget build(BuildContext context) {
    final dragging = context.state(sidebarDrag) is Dragging;
    final lit = _hovered || dragging;
    return MouseRegion(
      cursor: SystemMouseCursors.resizeColumn,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragUpdate: _drag,
        onHorizontalDragEnd: (_) =>
            unawaited(context.fire(sidebarReleased, null)),
        onHorizontalDragCancel: () =>
            unawaited(context.fire(sidebarReleased, null)),
        child: SizedBox(
          width: SidebarEdge.width,
          child: Center(
            child: AnimatedContainer(
              duration: Motion.hover.duration,
              curve: Motion.curve,
              width: lit ? 2 : 1,
              margin: const EdgeInsets.symmetric(vertical: 40),
              decoration: BoxDecoration(
                color: dragging
                    ? Tone.accent.color
                    : (lit
                          ? Tone.rule.color
                          : Tone.rule.color.withValues(alpha: 0)),
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
