import "package:desk/gen/desk/v1/layout.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";

/// A tab of another machine in this Mac's window, which names it
/// "@machine/project/tab" so one split holds tabs of several machines.
typedef RemoteTab = ({String machine, String project, String tab});

extension RemoteLeaf on RemoteTab {
  String get leaf => "@$machine/$project/$tab";
}

/// The remote tab [leaf] names, or null for a tab of this Mac. deskd's ids
/// never start with "@" or hold "/".
RemoteTab? remoteTabOf(String leaf) {
  if (!leaf.startsWith("@")) {
    return null;
  }
  final tabAt = leaf.lastIndexOf("/");
  final projectAt = tabAt < 1 ? -1 : leaf.lastIndexOf("/", tabAt - 1);
  if (projectAt <= 1) {
    return null;
  }
  final project = leaf.substring(projectAt + 1, tabAt);
  final tab = leaf.substring(tabAt + 1);
  if (project.isEmpty || tab.isEmpty) {
    return null;
  }
  return (machine: leaf.substring(1, projectAt), project: project, tab: tab);
}

extension SeenBy on WindowLayout {
  /// This window as [machine] reads it: its own tabs under their own ids,
  /// every other tab under the name the window gives it.
  WindowLayout seenBy(String machine) {
    String own(String leaf) => switch (remoteTabOf(leaf)) {
      (machine: final at, :final tab, project: _) when at == machine => tab,
      _ => leaf,
    };
    Split split(Split from) => switch (from.node) {
      SplitNodeLeaf(:final leaf) => Split(node: .leaf(own(leaf))),
      SplitNodeBranch(:final branch) => Split(
        node: .branch(
          Branch(
            id: branch.id,
            axis: branch.axis,
            ratio: branch.ratio,
            first: split(branch.first),
            second: split(branch.second),
          ),
        ),
      ),
      SplitNodeNotSet() => Split(),
    };
    return WindowLayout(
      root: hasRoot() ? split(root) : null,
      focusedTab: own(focusedTab),
      zoomedTab: own(zoomedTab),
    );
  }
}

extension SeenOn on WorkspaceSnapshot {
  /// [machine]'s workspace with this Mac's [window] in place of its own,
  /// which nobody looks at: the window on screen is this Mac's. The focused
  /// tab, when it is [machine]'s, is its project's last focused tab too.
  WorkspaceSnapshot seenOn(WindowLayout window, String machine) {
    final seen = window.seenBy(machine);
    final focused = seen.focusedTab;
    return deepCopy()
      ..window = seen
      ..projects
          .where((p) => p.tabs.any((t) => t.id == focused))
          .forEach((project) => project.focusedTab = focused);
  }
}
