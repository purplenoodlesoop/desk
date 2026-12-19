import "package:desk/app/glyph.dart";
import "package:desk/app/hover.dart";
import "package:desk/app/tone.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/keyboard/model/aim.dart";
import "package:desk/keyboard/model/command.dart";
import "package:desk/keyboard/model/hint.dart";
import "package:desk/keyboard/widget/command_button.dart";
import "package:desk/keyboard/widget/tip.dart";
import "package:desk/workspace/model/folder.dart";
import "package:desk/workspace/store/hovered_pane.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:desk/workspace/widget/new_tab_menu.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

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
  ]);

  @override
  Widget build(BuildContext context) => Tip(hints: _focus, child: child);
}

/// A tab's title in its header: its project, quiet, then its own name. The
/// project's folder shows on hover.
class TabTitle extends StatelessWidget {
  const TabTitle({required this.project, required this.name, super.key});

  final Project project;
  final String name;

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
                child: Text(
                  "${project.name} · ",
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
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
