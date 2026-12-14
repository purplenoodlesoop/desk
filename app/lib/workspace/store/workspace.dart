import "package:caffeine/caffeine.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/link/store/link.dart";
import "package:desk/workspace/model/shown.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

final workspace = Store<WorkspaceSnapshot>.accum((ctx) {
  ctx.on(incoming, (event) async* {
    if (event.hasWorkspace()) {
      yield event.workspace;
    }
  });
  return WorkspaceSnapshot();
}, debugLabel: "workspace");

final shownTabs = Store<IList<String>>.derive(
  (source) => workspace(source).shownTabs,
  debugLabel: "shownTabs",
);
