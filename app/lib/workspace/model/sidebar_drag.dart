import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:freezed_annotation/freezed_annotation.dart";

part "sidebar_drag.freezed.dart";

@freezed
sealed class SidebarDrag with _$SidebarDrag {
  const factory SidebarDrag.dragging(double width) = Dragging;
  const factory SidebarDrag.sent(Sidebar sidebar) = Sent;
}
