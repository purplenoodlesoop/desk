import "package:desk/gen/desk/v1/workspace.pb.dart";

abstract final class SidebarWidths {
  static const min = 160.0;
  static const max = 480.0;
  static const unset = 180.0;
}

extension SidebarWidth on Sidebar {
  double get open => width <= 0 ? SidebarWidths.unset : width;

  bool get pinned => !collapsed;

  Sidebar draggedTo(double width) =>
      deepCopy()..width = width.clamp(SidebarWidths.min, SidebarWidths.max);

  bool sameAs(Sidebar other) =>
      width == other.width && collapsed == other.collapsed;

  Sidebar get toggled => deepCopy()..collapsed = !collapsed;

  /// The sidebar with [machine]'s projects folded away, or back.
  Sidebar folding(String machine) {
    final folded = foldedMachines.contains(machine);
    final next = deepCopy();
    if (folded) {
      next.foldedMachines.remove(machine);
    } else {
      next.foldedMachines.add(machine);
    }
    return next;
  }
}
