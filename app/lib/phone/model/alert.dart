import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/workspace/model/tab_labels.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

/// A tab on a machine that has just started needing the owner.
typedef Alert = ({String machine, String tab, String title, String body});

/// The tabs listed in [after] that need the owner and did not in [before]:
/// one alert each. A tab hidden by its program (a finished ticket's
/// session) is not listed, so it never alerts.
IList<Alert> newlyNeeding(
  String machine,
  WorkspaceSnapshot before,
  WorkspaceSnapshot after,
) {
  final waiting = {
    for (final project in before.projects)
      for (final tab in project.listedTabs)
        if (tab.attention == Attention.ATTENTION_NEEDS_YOU) tab.id,
  };
  return [
    for (final project in after.projects)
      for (final tab in project.listedTabs)
        if (tab.attention == Attention.ATTENTION_NEEDS_YOU &&
            !waiting.contains(tab.id))
          (
            machine: machine,
            tab: tab.id,
            title: tab.name,
            body: "${project.name} · $machine needs you",
          ),
  ].lock;
}
