import "package:caffeine/caffeine.dart";
import "package:desk/attention/store/window_focus.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/link/model/call.dart";
import "package:desk/link/store/calls.dart";
import "package:desk/link/store/link.dart";
import "package:desk/workspace/model/shown.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

final viewWanted = Event<void>();

final viewReport = Store<ReportViewRequest>.accum((ctx) {
  ctx
    ..on(windowFocused).run((_) => viewWanted(ctx))
    ..on(shownTabs).run((_) => viewWanted(ctx))
    ..on(linked).parallel((_) async* {
      yield (_) => ReportViewRequest();
      viewWanted(ctx);
    })
    ..on(viewWanted).parallel((_) async* {
      // The window is this Mac's; each machine reports its own tabs in it.
      final snapshot = workspace(ctx);
      final report = ReportViewRequest(
        windowFocused: windowFocused(ctx),
        shownTabIds: shownTabs(ctx).where((id) => snapshot.tab(id) != null),
      );
      if (report.windowFocused == ctx.current.windowFocused &&
          report.shownTabIds.toIList() == ctx.current.shownTabIds.toIList()) {
        return;
      }
      yield (_) => report;
      call(
        ctx,
        Call(
          "report what is on screen",
          (desk) => desk.workspace.reportView(report),
        ),
      );
    });
  return ReportViewRequest(windowFocused: true);
});
