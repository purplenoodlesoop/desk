import "package:caffeine/caffeine.dart";
import "package:desk/workspace/model/sidebar_width.dart";
import "package:desk/workspace/store/workspace.dart";

final sidebarHovered = Event<bool>(debugLabel: "sidebarHovered");

final sidebarReveal = Store<bool>.accum((ctx) {
  ctx
    ..on(sidebarHovered, (inside) async* {
      if (!inside) {
        await Future<void>.delayed(const Duration(milliseconds: 350));
      }
      yield inside && !workspace(ctx).sidebar.pinned;
    }, concurrency: Concurrency.restart)
    ..on(workspace, (snapshot) async* {
      if (snapshot.sidebar.pinned && ctx.current) {
        yield false;
      }
    });
  return false;
}, debugLabel: "sidebarReveal");
