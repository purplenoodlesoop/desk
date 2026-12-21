import "dart:async";

import "package:caffeine/caffeine.dart";
import "package:desk/attention/store/window_focus.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/link/model/call.dart";
import "package:desk/link/store/calls.dart";
import "package:desk/link/store/link.dart";
import "package:desk/machine/store/remote.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

final viewWanted = Event<void>(debugLabel: "viewWanted");

final viewReport = Store<ReportViewRequest>.accum((ctx) {
  ctx
    ..on(windowFocused, (_) async* {
      unawaited(viewWanted(ctx));
    })
    ..on(shownTabs, (_) async* {
      unawaited(viewWanted(ctx));
    })
    ..on(onScreen, (_) async* {
      unawaited(viewWanted(ctx));
    })
    ..on(linked, (_) async* {
      yield ReportViewRequest();
      unawaited(viewWanted(ctx));
    })
    ..on(viewWanted, (_) async* {
      final report = ReportViewRequest(
        windowFocused: windowFocused(ctx) && onScreen(ctx),
        shownTabIds: shownTabs(ctx),
      );
      if (report.windowFocused == ctx.current.windowFocused &&
          report.shownTabIds.toIList() == ctx.current.shownTabIds.toIList()) {
        return;
      }
      yield report;
      unawaited(
        call(
          ctx,
          Call(
            "report what is on screen",
            (desk) => desk.workspace.reportView(report),
          ),
        ),
      );
    });
  return ReportViewRequest(windowFocused: true);
}, debugLabel: "viewReport");
