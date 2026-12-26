import "package:desk/gen/desk/v1/layout.pb.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

extension Tree on Split {
  IList<String> get leaves => switch (node) {
    SplitNodeLeaf(:final leaf) => IList([leaf]),
    SplitNodeBranch(:final branch) => branch.first.leaves.addAll(
      branch.second.leaves,
    ),
    SplitNodeNotSet() => const IListConst([]),
  };

  bool holds(String id) => leaves.contains(id);

  bool get isGroup => node is SplitNodeBranch;
}
