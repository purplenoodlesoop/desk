import "package:desk/gen/desk/v1/workspace.pb.dart";

extension Fold on Project {
  bool listsTabs({required bool shown}) => switch (folding) {
    Folding.FOLDING_OPEN => true,
    Folding.FOLDING_CLOSED => false,
    _ => shown,
  };

  Folding flipped({required bool shown}) {
    final listed = !listsTabs(shown: shown);
    if (listed == shown) {
      return Folding.FOLDING_AUTO;
    }
    return listed ? Folding.FOLDING_OPEN : Folding.FOLDING_CLOSED;
  }
}
