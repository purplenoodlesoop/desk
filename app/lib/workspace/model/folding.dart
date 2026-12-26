import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/workspace/model/nesting.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

extension Fold on Project {
  bool listsTabs({required bool shown}) => switch (folding) {
    Folding.FOLDING_OPEN => true,
    Folding.FOLDING_CLOSED => false,
    Folding.FOLDING_UNSPECIFIED || Folding.FOLDING_AUTO => shown,
  };

  /// Folded by hand, which also hides the projects inside it; one folded only
  /// because it is not on screen keeps them listed.
  bool get closed => folding == Folding.FOLDING_CLOSED;

  Folding flipped({required bool shown}) {
    final listed = !listsTabs(shown: shown);
    if (listed == shown) {
      return Folding.FOLDING_AUTO;
    }
    return listed ? Folding.FOLDING_OPEN : Folding.FOLDING_CLOSED;
  }
}

extension FoldedTree on Iterable<Project> {
  /// The projects as the sidebar lists them.
  IList<Nested> get tree => nested(closed: (project) => project.closed);
}
