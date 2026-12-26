import "package:caffeine/caffeine.dart";
import "package:desk/app/menu.dart";
import "package:desk/workspace/model/sidebar_width.dart";
import "package:desk/workspace/store/renaming.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:material_ui/material_ui.dart";

final sidebarHovered = Event<bool>();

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

  Stream<Edit<bool>> leave() async* {
    final ask = ++asked;
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (ask == asked && !inside && !held() && ctx.current) {
      yield (_) => false;
    }
  }

  ctx
    ..on(sidebarHovered).parallel((over) async* {
      inside = over;
      if (over) {
        yield (_) => !workspace(ctx).sidebar.pinned;
      } else {
        yield* leave();
      }
    })
    ..on(menuToggled).parallel((menu) async* {
      menus
        ..add(menu)
        ..removeWhere((each) => !each.isOpen);
      yield* leave();
    })
    ..on(renaming).parallel((_) => leave())
    ..on(workspace).parallel((snapshot) async* {
      if (snapshot.sidebar.pinned && ctx.current) {
        yield (_) => false;
      }
    });
  return false;
});
