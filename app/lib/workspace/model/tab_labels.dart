import "package:desk/gen/desk/v1/workspace.pb.dart";

extension TabLabels on Tab {
  bool get hidden => (labels["hidden"] ?? "").isNotEmpty;

  String get link => labels["link"] ?? "";
}

extension ListedTabs on Project {
  /// The tabs the sidebar lists, in its order: all but the hidden ones.
  List<Tab> get listedTabs => [
    for (final tab in tabs)
      if (!tab.hidden) tab,
  ];
}
