import "dart:async";

import "package:caffeine/caffeine.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/link/model/failure.dart";
import "package:desk/link/model/fault.dart";
import "package:desk/link/store/calls.dart";
import "package:desk/link/store/desk.dart";
import "package:desk/link/store/link.dart";
import "package:desk/workspace/model/sidebar_drag.dart";
import "package:desk/workspace/model/sidebar_width.dart";
import "package:desk/workspace/store/workspace.dart";

final sidebarDragged = Event<double>(debugLabel: "sidebarDragged");
final sidebarReleased = Event<void>(debugLabel: "sidebarReleased");

final sidebarDrag = Store<SidebarDrag?>.accum((ctx) {
  ctx
    ..on(sidebarDragged, (width) async* {
      yield SidebarDrag.dragging(width);
    })
    ..on(sidebarReleased, (_) async* {
      final drag = ctx.current;
      if (drag is! Dragging) {
        return;
      }
      final sidebar = workspace(ctx).sidebar.draggedTo(drag.width);
      yield SidebarDrag.sent(sidebar);
      try {
        await desk(ctx).workspace
            .setSidebar(SetSidebarRequest(sidebar: sidebar));
        if (workspace(ctx).sidebar.sameAs(sidebar)) {
          yield null;
        }
      } on Object catch (error) {
        yield null;
        unawaited(
          faulted(
            ctx,
            Fault(what: "change the sidebar", failure: Failure.of(error)),
          ),
        );
      }
    }, concurrency: Concurrency.queue)
    ..on(incoming, (event) async* {
      final drag = ctx.current;
      if (drag is Sent &&
          event.hasWorkspace() &&
          event.workspace.sidebar.sameAs(drag.sidebar)) {
        yield null;
      }
    });
  return null;
}, debugLabel: "sidebarDrag");
