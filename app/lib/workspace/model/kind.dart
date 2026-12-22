import "package:desk/gen/desk/v1/workspace.pb.dart";

extension KindTalks on TabKind {
  bool get converses =>
      this == TabKind.TAB_KIND_CLAUDE || this == TabKind.TAB_KIND_AGENT;
}

extension TabReads on Tab {
  /// Whether its conversation can be read without starting anything: Claude's
  /// is on disk, and an agent's once its deskd keeps it. Until then an agent
  /// has to run to replay its own.
  bool get readsAtRest => kind == TabKind.TAB_KIND_CLAUDE || kept;
}
