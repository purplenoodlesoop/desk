import "package:desk/app/double_click.dart";
import "package:desk/app/emoji.dart";
import "package:desk/app/glyph.dart";
import "package:desk/app/hover.dart";
import "package:desk/app/motion.dart";
import "package:desk/app/press.dart";
import "package:desk/app/ring.dart";
import "package:desk/app/tone.dart";
import "package:desk/claude/model/at_work.dart";
import "package:desk/claude/model/transcript.dart";
import "package:desk/claude/store/refused.dart";
import "package:desk/claude/widget/tab_watch.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/keyboard/model/command.dart";
import "package:desk/keyboard/model/hint.dart";
import "package:desk/keyboard/widget/tip.dart";
import "package:desk/workspace/model/drop_spot.dart";
import "package:desk/workspace/store/renaming.dart";
import "package:desk/workspace/store/tab_actions.dart";
import "package:desk/workspace/widget/counts.dart";
import "package:desk/workspace/widget/marks.dart";
import "package:desk/workspace/widget/rename_field.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart" hide Tab;

class TabFace extends StatelessWidget {
  const TabFace({
    required this.tab,
    required this.focused,
    this.away,
    this.onScreen = true,
    this.spot,
    this.onTap,
    this.onSecondaryTapDown,
    this.close,
    super.key,
  });

  final Tab tab;
  final bool focused;

  /// Its project, when the tab stands apart from it, among those that wait
  /// for the owner.
  final Project? away;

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
    final away = this.away;
    final wash = away == null
        ? Tone.accentWash.color.withValues(alpha: focused ? 1 : 0)
        : (tab.asks ? Tone.amberRing.color : Tone.accentWash.color);
    final style = TextStyle(
      fontSize: 12.5,
      color: focused || away != null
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
            if (onScreen && !focused && away == null)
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
                color: wash,
                borderRadius: BorderRadius.circular(7),
              ),
              foreground: spot == Spot.onto || (focused && away != null)
                  ? Tone.accent.color.inset(7)
                  : null,
              child: Container(
                height: 28,
                padding: const EdgeInsets.only(left: 10, right: 8),
                child: Row(
                  spacing: 8,
                  children: [
                    Row(
                      spacing: 3,
                      children: [
                        if (tab.forkedFrom.isNotEmpty)
                          GlyphIcon(
                            Glyph.fork,
                            color: Tone.quiet.color,
                            size: 11,
                          ),
                        _Mark(entry: tab, done: away != null && !tab.asks),
                      ],
                    ),
                    Expanded(
                      child: editing
                          ? RenameField(
                              name: tab.name,
                              style: style,
                              onRenamed: (name) =>
                                  context.fire(tabRenamed, (tab.id, name)),
                            )
                          : DoubleClick(
                              onDoubleClick: () => context.fire(renameStarted, (
                                id: tab.id,
                                place: RenamePlace.sidebar,
                              )),
                              child: _Name(
                                project: away?.name,
                                name: tab.name,
                                style: style,
                              ),
                            ),
                    ),
                    Stack(
                      alignment: Alignment.centerRight,
                      children: [
                        Reveal(
                          shown: !hovered || close == null,
                          child: tab.kind == TabKind.TAB_KIND_SHELL
                              ? const SizedBox.shrink()
                              : RunningInTab(entry: tab),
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

/// The tab's name, after its project's where it stands apart. Short of room,
/// the project's gives way first, since the tab's tells more.
class _Name extends StatelessWidget {
  const _Name({required this.project, required this.name, required this.style});

  final String? project;
  final String name;
  final TextStyle style;

  Widget _text(String text, TextStyle style) => Text.rich(
    emojiSpan(text),
    style: style,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
  );

  @override
  Widget build(BuildContext context) {
    final project = this.project;
    if (project == null) {
      return _text(name, style);
    }
    final quiet = style.copyWith(color: Tone.muted.color);
    return LayoutBuilder(
      builder: (context, constraints) => Row(
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.35),
            child: _text(project, quiet),
          ),
          Text(" · ", style: quiet),
          Flexible(child: _text(name, style)),
        ],
      ),
    );
  }
}

/// Its mark turns while its main session works; what that has started is
/// counted beside the name.
class _Mark extends TabWatch<bool> {
  _Mark({required this.entry, required this.done}) : super(tab: entry.id);

  final Tab entry;

  /// It is done, and the owner has not seen it.
  final bool done;

  @override
  bool pick(IMap<String, Transcript> value) => value.atWork(entry).main;

  @override
  Widget show(BuildContext context, bool value) {
    final refused = context.state(refusedTabs).contains(tab);
    final claude = entry.kind != TabKind.TAB_KIND_SHELL;
    final color = refused
        ? Tone.red.color
        : (entry.asks
              ? Tone.amber.color
              : (claude ? Tone.accent.color : Tone.muted.color));
    return SizedBox(
      width: 14,
      child: Center(
        child: done && !refused
            ? GlyphIcon(Glyph.check, color: color, size: 12)
            : KindMark(
                kind: entry.kind,
                color: color,
                spinning: claude && !refused && !entry.asks && value,
              ),
      ),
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
