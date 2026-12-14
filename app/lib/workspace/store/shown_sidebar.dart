import "package:caffeine/caffeine.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/workspace/model/sidebar_drag.dart";
import "package:desk/workspace/model/sidebar_width.dart";
import "package:desk/workspace/store/sidebar_drag.dart";
import "package:desk/workspace/store/workspace.dart";

final shownSidebar = Store<Sidebar>.derive((source) {
  final stored = workspace(source).sidebar;
  return switch (sidebarDrag(source)) {
    Dragging(:final width) => stored.draggedTo(width),
    Sent(:final sidebar) => sidebar,
    null => stored,
  };
}, debugLabel: "shownSidebar");
