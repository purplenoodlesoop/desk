import "dart:async";

import "package:desk/app/motion.dart";
import "package:desk/app/tone.dart";
import "package:desk/workspace/model/sidebar_width.dart";
import "package:desk/workspace/store/shown_sidebar.dart";
import "package:desk/workspace/store/sidebar_reveal.dart";
import "package:desk/workspace/widget/sidebar.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

class FloatingSidebar extends StatelessWidget {
  const FloatingSidebar({super.key});

  static const inset = 6.0;
  static const reach = 8.0;
  static const clearOfButtons = 40.0;

  @override
  Widget build(BuildContext context) {
    final sidebar = context.state(shownSidebar);
    if (sidebar.pinned) {
      return const SizedBox.shrink();
    }
    final revealed = context.state(sidebarReveal);
    final width = sidebar.open + 3 * inset;
    return Stack(
      children: [
        const Positioned(
          left: 0,
          top: clearOfButtons,
          bottom: 0,
          width: reach,
          child: _Hover(child: SizedBox.expand()),
        ),
        AnimatedPositioned(
          duration: Motion.fold.duration,
          curve: Motion.curve,
          left: revealed ? 0 : -width - 4 * inset,
          top: 0,
          bottom: 0,
          width: width,
          child: const _Hover(
            child: Padding(
              padding: EdgeInsets.fromLTRB(inset, inset, 0, inset),
              child: _Panel(),
            ),
          ),
        ),
      ],
    );
  }
}

class _Hover extends StatelessWidget {
  const _Hover({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => MouseRegion(
    onEnter: (_) => unawaited(context.fire(sidebarHovered, true)),
    onExit: (_) => unawaited(context.fire(sidebarHovered, false)),
    child: child,
  );
}

class _Panel extends StatelessWidget {
  const _Panel();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(FloatingSidebar.inset),
    decoration: BoxDecoration(
      color: Tone.sheet.color,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: Tone.edge.color),
      boxShadow: [
        BoxShadow(
          color: Tone.ground.color.withValues(alpha: 0.7),
          blurRadius: 32,
          offset: const Offset(8, 0),
        ),
      ],
    ),
    child: const SidebarContent(),
  );
}
