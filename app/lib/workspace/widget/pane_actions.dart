import "dart:async";

import "package:desk/app/double_click.dart";
import "package:desk/app/emoji.dart";
import "package:desk/app/glyph.dart";
import "package:desk/app/hover.dart";
import "package:desk/app/press.dart";
import "package:desk/app/tone.dart";
import "package:desk/claude/widget/items.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/keyboard/model/aim.dart";
import "package:desk/keyboard/model/command.dart";
import "package:desk/keyboard/model/hint.dart";
import "package:desk/keyboard/widget/command_button.dart";
import "package:desk/keyboard/widget/tip.dart";
import "package:desk/workspace/model/folder.dart";
import "package:desk/workspace/model/tab_labels.dart";
import "package:desk/workspace/store/hovered_pane.dart";
import "package:desk/workspace/store/renaming.dart";
import "package:desk/workspace/store/tab_actions.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:desk/workspace/widget/new_tab_menu.dart";
import "package:desk/workspace/widget/rename_field.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart" hide Tab;

class PaneActions extends StatelessWidget {
  const PaneActions({required this.project, required this.tab, super.key});

  final Project project;
  final String tab;

  @override
  Widget build(BuildContext context) {
    final window = context.state(workspace).window;
    final focused = window.focusedTab == tab;
    final aim = Aim.tab(tab);
    final zoomed = window.zoomedTab == tab;
    return Reveal(
      shown: focused || context.state(hoveredPane) == tab,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 2,
        children: [
          NewTabMenu(aim: aim),
          CommandButton(command: Command.find, glyph: Glyph.search, aim: aim),
          CommandButton(
            command: Command.zoomTab,
            glyph: zoomed ? Glyph.unzoom : Glyph.zoom,
            active: zoomed,
            label: zoomed ? "Unzoom" : null,
            aim: aim,
          ),
          CommandButton(command: Command.hideTab, glyph: Glyph.minus, aim: aim),
        ],
      ),
    );
  }
}

class PaneTitle extends StatelessWidget {
  const PaneTitle({required this.child, super.key});

  final Widget child;

  static const _focus = IListConst([
    Hint.command(Command.focusLeft),
    Hint.command(Command.focusRight),
    Hint.command(Command.focusUp),
    Hint.command(Command.focusDown),
    Hint.command(Command.focusNext),
    Hint.command(Command.focusPrevious),
  ]);

  @override
  Widget build(BuildContext context) => Tip(hints: _focus, child: child);
}

/// A tab's title in its header: its project, quiet, then its own name. The
/// project's folder shows on hover.
class TabTitle extends StatelessWidget {
  const TabTitle({required this.project, required this.tab, super.key});

  final Project project;
  final Tab tab;

  static const _style = TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600);

  @override
  Widget build(BuildContext context) => PaneTitle(
    child: LayoutBuilder(
      builder: (context, constraints) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Short of room, the tab's own name is kept and the project's goes.
          if (constraints.maxWidth >= 140)
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: constraints.maxWidth * 0.45,
              ),
              child: Tooltip(
                message: project.folder.abbreviated,
                child: Text.rich(
                  emojiSpan("${project.name} · "),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: Tone.quiet.color,
                  ),
                ),
              ),
            ),
          Flexible(
            child:
                context.state(renaming) ==
                    (id: tab.id, place: RenamePlace.header)
                ? RenameField(
                    name: tab.name,
                    style: _style,
                    onRenamed: (name) =>
                        unawaited(context.fire(tabRenamed, (tab.id, name))),
                  )
                : tab.link.isNotEmpty
                ? Tooltip(
                    message: tab.link,
                    child: Press(
                      onTap: () => unawaited(openLink(tab.link)),
                      child: _Name(name: tab.name),
                    ),
                  )
                : DoubleClick(
                    onDoubleClick: () => unawaited(
                      context.fire(renameStarted, (
                        id: tab.id,
                        place: RenamePlace.header,
                      )),
                    ),
                    child: _Name(name: tab.name),
                  ),
          ),
        ],
      ),
    ),
  );
}

class _Name extends StatelessWidget {
  const _Name({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) => Text.rich(
    emojiSpan(name),
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: TabTitle._style,
  );
}
