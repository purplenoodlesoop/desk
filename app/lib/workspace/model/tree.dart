import "package:desk/gen/desk/v1/layout.pb.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

extension Tree on Split {
  IList<String> get leaves => switch (whichNode()) {
    Split_Node.leaf => IList([leaf]),
    Split_Node.branch => branch.first.leaves.addAll(branch.second.leaves),
    Split_Node.notSet => const IListConst([]),
  };

  bool holds(String id) => leaves.contains(id);

  bool get isGroup => whichNode() == Split_Node.branch;
}
