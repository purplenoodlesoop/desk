import "package:desk/claude/model/at_work.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/workspace/model/tab_labels.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

/// A tab on a machine that has just started needing the owner.
typedef Alert = ({String machine, String tab, String title, String body});

extension WaitingTabs on WorkspaceSnapshot {
  /// The listed tabs that ask the owner something, by id: one that is only done
  /// and not seen is none of them. A tab hidden by its program (a finished
  /// ticket's session) is not listed, so it never alerts.
  ISet<String> get waiting => {
    for (final project in projects)
      for (final tab in project.listedTabs)
        if (tab.asks) tab.id,
  }.lock;
}

/// The tabs that need the owner in [after] and are not in [before]: one alert
/// each.
IList<Alert> newlyNeeding(
  String machine,
  ISet<String> before,
  WorkspaceSnapshot after,
) {
  final starting = after.waiting.removeAll(before);
  return [
    for (final project in after.projects)
      for (final tab in project.listedTabs)
        if (starting.contains(tab.id))
          (
            machine: machine,
            tab: tab.id,
            title: tab.name,
            body: "${project.name} · $machine needs you",
          ),
  ].lock;
}
