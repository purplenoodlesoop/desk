import "dart:async";

import "package:desk/app/motion.dart";
import "package:desk/app/tone.dart";
import "package:flutter/rendering.dart";
import "package:material_ui/material_ui.dart";

class PromptHeader extends StatelessWidget {
  const PromptHeader({required this.full, required this.compact, super.key});

  final Widget full;
  final Widget compact;

  @override
  Widget build(BuildContext context) => SliverResizingHeader(
    minExtentPrototype: SelectionContainer.disabled(
      child: _Pinned(child: compact),
    ),
    maxExtentPrototype: SelectionContainer.disabled(
      child: Padding(padding: const EdgeInsets.only(top: 1), child: full),
    ),
    child: LayoutBuilder(
      builder: (context, constraints) => Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: ClipRect(
              child: OverflowBox(
                alignment: Alignment.bottomCenter,
                maxHeight: double.infinity,
                child: full,
              ),
            ),
          ),
          if (constraints.maxHeight <= constraints.minHeight + 0.5)
            Positioned.fill(
              child: SelectionContainer.disabled(
                child: _Pinned(child: compact),
              ),
            ),
        ],
      ),
    ),
  );
}

class _Pinned extends StatelessWidget {
  const _Pinned({required this.child});

  final Widget child;

  void _toTurnStart(BuildContext context) {
    final sliver = context.findAncestorRenderObjectOfType<RenderSliver>();
    if (sliver == null) {
      return;
    }
    unawaited(
      Scrollable.of(context).position.animateTo(
        sliver.constraints.precedingScrollExtent,
        duration: Motion.fold.duration,
        curve: Motion.curve,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: () => _toTurnStart(context),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: Tone.card.color,
        boxShadow: [
          BoxShadow(
            color: Tone.shadow.color,
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
        child: child,
      ),
    ),
  );
}
