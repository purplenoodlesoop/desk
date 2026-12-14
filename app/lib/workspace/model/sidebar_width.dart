import "package:desk/gen/desk/v1/workspace.pb.dart";

abstract final class SidebarWidths {
  static const min = 160.0;
  static const max = 480.0;
  static const unset = 180.0;
  static const rail = 56.0;
  static const railBelow = 110.0;
}

extension SidebarWidth on Sidebar {
  double get open => width <= 0 ? SidebarWidths.unset : width;

  double get shown => collapsed ? SidebarWidths.rail : open;

  Sidebar draggedTo(double width) => width < SidebarWidths.railBelow
      ? Sidebar(width: this.width, collapsed: true)
      : Sidebar(
          width: width.clamp(SidebarWidths.min, SidebarWidths.max),
          collapsed: false,
        );

  bool sameAs(Sidebar other) =>
      width == other.width && collapsed == other.collapsed;

  Sidebar get toggled => Sidebar(width: width, collapsed: !collapsed);
}
