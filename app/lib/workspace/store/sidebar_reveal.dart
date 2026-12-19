import "package:caffeine/caffeine.dart";
import "package:desk/app/menu.dart";
import "package:desk/workspace/model/sidebar_width.dart";
import "package:desk/workspace/store/renaming.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:material_ui/material_ui.dart";

final sidebarHovered = Event<bool>(debugLabel: "sidebarHovered");

/// Whether the unpinned sidebar is out: from the pointer reaching it until a
/// moment after the pointer left, or for as long as a name in it is being
/// edited or a menu is open.
final sidebarReveal = Store<bool>.accum((ctx) {
  var inside = false;
  var asked = 0;
  final menus = <MenuController>{};

  bool held() =>
      renaming(ctx)?.place == RenamePlace.sidebar ||
      menus.any((menu) => menu.isOpen);

  Stream<bool> leave() async* {
    final ask = ++asked;
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (ask == asked && !inside && !held() && ctx.current) {
      yield false;
    }
  }

  ctx
    ..on(sidebarHovered, (over) async* {
      inside = over;
      if (over) {
        yield !workspace(ctx).sidebar.pinned;
      } else {
        yield* leave();
      }
    })
    ..on(menuToggled, (menu) async* {
      menus
        ..add(menu)
        ..removeWhere((each) => !each.isOpen);
      yield* leave();
    })
    ..on(renaming, (_) => leave())
    ..on(workspace, (snapshot) async* {
      if (snapshot.sidebar.pinned && ctx.current) {
        yield false;
      }
    });
  return false;
}, debugLabel: "sidebarReveal");
