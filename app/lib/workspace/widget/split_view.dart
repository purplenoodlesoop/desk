import "dart:async";

import "package:desk/app/motion.dart";
import "package:desk/app/tone.dart";
import "package:desk/gen/desk/v1/layout.pb.dart" as layout;
import "package:desk/workspace/model/geometry.dart";
import "package:desk/workspace/store/actions.dart";
import "package:flutter/rendering.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

typedef LeafBuilder = Widget Function(String id);

class SplitView extends StatelessWidget {
  const SplitView({
    required this.split,
    required this.gap,
    required this.leaf,
    super.key,
  });

  final layout.Split split;
  final double gap;
  final LeafBuilder leaf;

  @override
  Widget build(BuildContext context) => switch (split.whichNode()) {
    layout.Split_Node.leaf => KeyedSubtree(
      key: ValueKey(split.leaf),
      child: leaf(split.leaf),
    ),
    layout.Split_Node.branch => _Branch(
      branch: split.branch,
      gap: gap,
      leaf: leaf,
    ),
    layout.Split_Node.notSet => const SizedBox.shrink(),
  };
}

class _Branch extends StatelessWidget {
  const _Branch({required this.branch, required this.gap, required this.leaf});

  final layout.Branch branch;
  final double gap;
  final LeafBuilder leaf;

  @override
  Widget build(BuildContext context) {
    final vertical = branch.axis == layout.Axis.AXIS_COLUMN;
    final share = (branch.share * 1000).round();
    return Flex(
      direction: vertical ? Axis.vertical : Axis.horizontal,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          flex: share,
          child: SplitView(split: branch.first, gap: gap, leaf: leaf),
        ),
        _Divider(branch: branch, gap: gap, vertical: vertical),
        Expanded(
          flex: 1000 - share,
          child: SplitView(split: branch.second, gap: gap, leaf: leaf),
        ),
      ],
    );
  }
}

class _Divider extends StatefulWidget {
  const _Divider({
    required this.branch,
    required this.gap,
    required this.vertical,
  });

  final layout.Branch branch;
  final double gap;
  final bool vertical;

  @override
  State<_Divider> createState() => _DividerState();
}

class _DividerState extends State<_Divider> {
  var _hovered = false;
  var _dragging = false;

  void _dragged(Offset global) {
    final flex = context.findAncestorRenderObjectOfType<RenderFlex>();
    if (flex == null || !flex.hasSize) {
      return;
    }
    final vertical = widget.vertical;
    final gap = widget.gap;
    final local = flex.globalToLocal(global);
    final length = (vertical ? flex.size.height : flex.size.width) - gap;
    if (length <= 0) {
      return;
    }
    final along = vertical ? local.dy : local.dx;
    final ratio = ((along - gap / 2) / length).clamp(0.1, 0.9);
    unawaited(context.fire(ratioDragged, (widget.branch.id, ratio)));
  }

  @override
  Widget build(BuildContext context) {
    final vertical = widget.vertical;
    final lit = _hovered || _dragging;
    return MouseRegion(
      cursor: vertical
          ? SystemMouseCursors.resizeRow
          : SystemMouseCursors.resizeColumn,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanStart: (_) => setState(() => _dragging = true),
        onPanEnd: (_) => setState(() => _dragging = false),
        onPanCancel: () => setState(() => _dragging = false),
        onPanUpdate: (details) => _dragged(details.globalPosition),
        child: SizedBox(
          width: vertical ? null : widget.gap,
          height: vertical ? widget.gap : null,
          child: Center(
            child: AnimatedContainer(
              duration: Motion.hover.duration,
              curve: Motion.curve,
              width: vertical ? null : 2,
              height: vertical ? 2 : null,
              margin: vertical
                  ? const EdgeInsets.symmetric(horizontal: 12)
                  : const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: Tone.accent.color.withValues(alpha: lit ? 0.55 : 0),
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
