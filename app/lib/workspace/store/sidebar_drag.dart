import "package:caffeine/caffeine.dart";
import "package:desk/gen/desk/v1/events.pb.dart" show EventKindWorkspace;
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/link/model/failure.dart";
import "package:desk/link/model/fault.dart";
import "package:desk/link/store/calls.dart";
import "package:desk/link/store/desk.dart";
import "package:desk/link/store/link.dart";
import "package:desk/workspace/model/sidebar_drag.dart";
import "package:desk/workspace/model/sidebar_width.dart";
import "package:desk/workspace/store/workspace.dart";

final sidebarDragged = Event<double>();
final sidebarReleased = Event<void>();

final sidebarDrag = Store<SidebarDrag?>.accum((ctx) {
  ctx
    ..on(sidebarDragged).set(SidebarDrag.dragging)
    ..on(sidebarReleased).queue((_) async* {
      final drag = ctx.current;
      if (drag is! Dragging) {
        return;
      }
      final sidebar = workspace(ctx).sidebar.draggedTo(drag.width);
      yield (_) => SidebarDrag.sent(sidebar);
      try {
        await desk(ctx).workspace
            .setSidebar(SetSidebarRequest(sidebar: sidebar));
        if (workspace(ctx).sidebar.sameAs(sidebar)) {
          yield (_) => null;
        }
      } on Object catch (error) {
        yield (_) => null;
        faulted(
          ctx,
          Fault(what: "change the sidebar", failure: Failure.of(error)),
        );
      }
    })
    ..on(incoming).parallel((event) async* {
      final drag = ctx.current;
      if (event.kind case EventKindWorkspace(:final workspace)
          when drag is Sent && workspace.sidebar.sameAs(drag.sidebar)) {
        yield (_) => null;
      }
    });
  return null;
});
