import "package:desk/gen/desk/v1/layout.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/workspace/model/shown.dart";
import "package:desk/workspace/model/tree.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:freezed_annotation/freezed_annotation.dart";

part "run.freezed.dart";

@freezed
sealed class Run with _$Run {
  const factory Run.single(Tab tab) = Single;
  const factory Run.group(Split group) = Group;
}

extension Runs on Project {
  IList<Run> get runs => tabs.fold(const IListConst<Run>([]), (runs, tab) {
    final group = groupOf(tab.id);
    if (group == null) {
      return runs.add(Run.single(tab));
    }
    final emitted = runs.any((run) => run is Group && run.group.holds(tab.id));
    return emitted ? runs : runs.add(Run.group(group));
  });
}
