import "package:collection/collection.dart";
import "package:desk/gen/desk/v1/layout.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/workspace/model/tree.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

extension ProjectShown on Project {
  Split? groupOf(String tabId) =>
      splits.firstWhereOrNull((split) => split.isGroup && split.holds(tabId));

  Tab? tab(String id) => tabs.firstWhereOrNull((tab) => tab.id == id);

  Split? get shown {
    if (focusedTab.isEmpty || tab(focusedTab) == null) {
      return null;
    }
    final group = groupOf(focusedTab);
    if (zoomedTab.isNotEmpty && (group?.holds(zoomedTab) ?? false)) {
      return Split(leaf: zoomedTab);
    }
    return group ?? Split(leaf: focusedTab);
  }

  IList<String> get shownTabs => shown?.leaves ?? const IListConst([]);
}

extension WorkspaceShown on WorkspaceSnapshot {
  Project? project(String id) =>
      projects.firstWhereOrNull((project) => project.id == id);

  Project? projectOfTab(String tabId) => projects.firstWhereOrNull(
    (project) => project.tabs.any((tab) => tab.id == tabId),
  );

  Tab? tab(String id) => projectOfTab(id)?.tab(id);

  Split? get shownCards {
    if (!window.hasRoot()) {
      return null;
    }
    final zoomed = window.zoomedProject;
    if (zoomed.isNotEmpty && window.root.holds(zoomed)) {
      return Split(leaf: zoomed);
    }
    return window.root;
  }

  IList<String> get shownProjects => shownCards?.leaves ?? const IListConst([]);

  IList<String> get shownTabs => shownProjects
      .map(project)
      .nonNulls
      .expand((project) => project.shownTabs)
      .toIList();

  Project? get focusedProject => project(window.focusedProject);

  String get focusedTab => focusedProject?.focusedTab ?? "";
}
