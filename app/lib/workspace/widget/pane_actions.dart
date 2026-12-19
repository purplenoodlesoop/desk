import "package:desk/app/glyph.dart";
import "package:desk/app/hover.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/keyboard/model/aim.dart";
import "package:desk/keyboard/model/command.dart";
import "package:desk/keyboard/model/hint.dart";
import "package:desk/keyboard/widget/command_button.dart";
import "package:desk/keyboard/widget/tip.dart";
import "package:desk/workspace/model/shown.dart";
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
    final focused =
        project.focusedTab == tab &&
        context.state(workspace).window.focusedProject == project.id;
    final aim = Aim.tab(tab);
    final zoomed =
        context.state(workspace).window.zoomedProject == project.id &&
        (project.groupOf(tab) == null || project.zoomedTab == tab);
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
