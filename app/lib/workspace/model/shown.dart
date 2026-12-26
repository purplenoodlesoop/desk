import "package:collection/collection.dart";
import "package:desk/gen/desk/v1/layout.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/workspace/model/tree.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

extension ProjectShown on Project {
  Tab? tab(String id) => tabs.firstWhereOrNull((tab) => tab.id == id);
}

/// What the window shows: one split of tabs from any project, or the zoomed
/// tab alone.
extension WorkspaceShown on WorkspaceSnapshot {
  Project? project(String id) =>
      projects.firstWhereOrNull((project) => project.id == id);

  Project? projectOfTab(String tabId) => projects.firstWhereOrNull(
    (project) => project.tabs.any((tab) => tab.id == tabId),
  );

  Tab? tab(String id) => projectOfTab(id)?.tab(id);

  /// The split drawn: the zoomed tab alone while one is zoomed.
  Split? get shownSplit {
    if (!window.hasRoot()) {
      return null;
    }
    final zoomed = window.zoomedTab;
    if (zoomed.isNotEmpty && window.root.holds(zoomed)) {
      return Split(node: .leaf(zoomed));
    }
    return window.root;
  }

  /// The tabs drawn, in the split's order.
  IList<String> get shownTabs => shownSplit?.leaves ?? const IListConst([]);

  /// The projects with a tab drawn, in the order their first tab shows.
  IList<String> get shownProjects =>
      shownTabs.map((tab) => projectOfTab(tab)?.id).nonNulls.toSet().toIList();

  String get focusedTab => window.focusedTab;

  Project? get focusedProject => projectOfTab(window.focusedTab);
}
