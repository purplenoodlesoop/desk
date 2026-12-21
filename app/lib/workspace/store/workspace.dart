import "package:caffeine/caffeine.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/link/store/link.dart";
import "package:desk/machine/model/remote_tab.dart";
import "package:desk/machine/store/screen.dart";
import "package:desk/workspace/model/shown.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

/// The workspace as this machine's deskd sends it.
final deskWorkspace = Store<WorkspaceSnapshot>.accum((ctx) {
  ctx.on(incoming, (event) async* {
    if (event.hasWorkspace()) {
      yield event.workspace;
    }
  });
  return WorkspaceSnapshot();
}, debugLabel: "deskWorkspace");

/// The workspace as the window shows it: this Mac's as its deskd sends it;
/// another machine's with this Mac's window in place of its own.
final workspace = Store<WorkspaceSnapshot>.accum((ctx) {
  WorkspaceSnapshot seen() => switch (screen(ctx).machine) {
    null => deskWorkspace(ctx),
    final machine => deskWorkspace(ctx).seenOn(screenWindow(ctx), machine),
  };

  ctx
    ..on(deskWorkspace, (_) async* {
      yield seen();
    })
    ..on(screenWindow, (_) async* {
      yield seen();
    });
  return seen();
}, debugLabel: "workspace");

final shownTabs = Store<IList<String>>.derive(
  (source) => workspace(source).shownTabs,
  debugLabel: "shownTabs",
);
