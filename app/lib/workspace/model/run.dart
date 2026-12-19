import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:freezed_annotation/freezed_annotation.dart";

part "run.freezed.dart";

/// A row of a project's tab list in the sidebar.
@freezed
sealed class Run with _$Run {
  const factory Run.single(Tab tab) = Single;
}

extension Runs on Project {
  IList<Run> get runs => tabs.map(Run.single).toIList();
}
