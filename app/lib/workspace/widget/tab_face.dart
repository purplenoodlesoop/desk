import "dart:async";

import "package:desk/app/double_click.dart";
import "package:desk/app/emoji.dart";
import "package:desk/app/hover.dart";
import "package:desk/app/motion.dart";
import "package:desk/app/press.dart";
import "package:desk/app/ring.dart";
import "package:desk/app/tone.dart";
import "package:desk/claude/store/refused.dart";
import "package:desk/claude/widget/subagent_count.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/keyboard/model/command.dart";
import "package:desk/keyboard/model/hint.dart";
import "package:desk/keyboard/widget/tip.dart";
import "package:desk/workspace/model/drop_spot.dart";
import "package:desk/workspace/store/renaming.dart";
import "package:desk/workspace/store/tab_actions.dart";
import "package:desk/workspace/widget/marks.dart";
import "package:desk/workspace/widget/rename_field.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart" hide Tab;

class TabFace extends StatelessWidget {
  const TabFace({
    required this.tab,
    required this.focused,
    this.onScreen = true,
    this.spot,
    this.onTap,
    this.onSecondaryTapDown,
    this.close,
    super.key,
  });

  final Tab tab;
  final bool focused;

  /// Whether the tab is on screen: on-screen tabs read bright with a thin
  /// accent bar, the rest are dimmed, so the sidebar shows what is visible.
  final bool onScreen;
  final Spot? spot;
  final VoidCallback? onTap;
  final GestureTapDownCallback? onSecondaryTapDown;
  final Widget? close;

  static const _steps = IListConst([
    Hint.command(Command.previousTab),
    Hint.command(Command.nextTab),
  ]);

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: 12.5,
      color: focused
          ? Tone.bright.color
          : (onScreen ? Tone.text.color : Tone.quiet.color),
    );
    final editing =
        context.state(renaming) == (id: tab.id, place: RenamePlace.sidebar);
    final close = this.close;
    return Tip(
      hints: _steps,
      child: Hover(
        builder: (context, hovered) => Stack(
          clipBehavior: Clip.none,
          children: [
            if (onScreen && !focused)
              Positioned(
                left: 2,
                top: 7,
                bottom: 7,
                child: Container(
                  width: 2,
                  decoration: BoxDecoration(
                    color: Tone.accent.color,
                    borderRadius: BorderRadius.circular(1),
                  ),
                ),
              ),
            Press(
              onTap: onTap,
              onSecondaryTapDown: onSecondaryTapDown,
              decoration: BoxDecoration(
                color: focused
                    ? Tone.accentWash.color
                    : Tone.accentWash.color.withValues(alpha: 0),
                borderRadius: BorderRadius.circular(7),
              ),
              foreground: spot == Spot.onto ? Tone.accent.color.inset(7) : null,
              child: Container(
                height: 28,
                padding: const EdgeInsets.only(left: 10, right: 8),
                child: Row(
                  spacing: 8,
                  children: [
                    _Mark(tab: tab),
                    Expanded(
                      child: editing
                          ? RenameField(
                              name: tab.name,
                              style: style,
                              onRenamed: (name) => unawaited(
                                context.fire(tabRenamed, (tab.id, name)),
                              ),
                            )
                          : DoubleClick(
                              onDoubleClick: () => unawaited(
                                context.fire(renameStarted, (
                                  id: tab.id,
                                  place: RenamePlace.sidebar,
                                )),
                              ),
                              child: Text.rich(
                                emojiSpan(tab.name),
                                style: style,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                    ),
                    Stack(
                      alignment: Alignment.centerRight,
                      children: [
                        Reveal(
                          shown: !hovered || close == null,
                          child: tab.attention == Attention.ATTENTION_UNSEEN
                              ? const AttentionDot(
                                  attention: Attention.ATTENTION_UNSEEN,
                                )
                              : const SizedBox.shrink(),
                        ),
                        if (close != null) Reveal(shown: hovered, child: close),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            _Line(shown: spot == Spot.before, top: true),
            _Line(shown: spot == Spot.after, top: false),
          ],
        ),
      ),
    );
  }
}

class _Mark extends StatelessWidget {
  const _Mark({required this.tab});

  final Tab tab;

  @override
  Widget build(BuildContext context) {
    final refused = context.state(refusedTabs).contains(tab.id);
    final waiting =
        tab.attention == Attention.ATTENTION_NEEDS_YOU ||
        tab.activity == Activity.ACTIVITY_WAITING;
    final claude = tab.kind != TabKind.TAB_KIND_SHELL;
    final color = refused
        ? Tone.red.color
        : (waiting
              ? Tone.amber.color
              : (claude ? Tone.accent.color : Tone.muted.color));
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 14,
          child: Center(
            child: KindMark(
              kind: tab.kind,
              color: color,
              spinning:
                  claude &&
                  !refused &&
                  !waiting &&
                  tab.activity == Activity.ACTIVITY_WORKING,
            ),
          ),
        ),
        if (claude) SubagentCount(tab: tab.id),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.shown, required this.top});

  final bool shown;
  final bool top;

  @override
  Widget build(BuildContext context) => Positioned(
    left: 6,
    right: 6,
    top: top ? -1 : null,
    bottom: top ? null : -1,
    height: 2,
    child: IgnorePointer(
      child: AnimatedOpacity(
        opacity: shown ? 1 : 0,
        duration: Motion.press.duration,
        curve: Motion.curve,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Tone.accent.color,
            borderRadius: BorderRadius.circular(1),
          ),
        ),
      ),
    ),
  );
}
