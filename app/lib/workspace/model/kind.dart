import "package:desk/gen/desk/v1/workspace.pb.dart";

extension KindTalks on TabKind {
  bool get converses =>
      this == TabKind.TAB_KIND_CLAUDE || this == TabKind.TAB_KIND_AGENT;
}
