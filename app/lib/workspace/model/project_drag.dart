import "package:freezed_annotation/freezed_annotation.dart";

part "project_drag.freezed.dart";

@freezed
abstract class ProjectDrag with _$ProjectDrag {
  const factory ProjectDrag(String id) = _ProjectDrag;
}
