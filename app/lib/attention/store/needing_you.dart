import "package:caffeine/caffeine.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/workspace/store/workspace.dart";

final needingYou = Store<int>.derive(
  (source) =>
      workspace(source).projects
          .expand((project) => project.tabs)
          .where((tab) => tab.attention == Attention.ATTENTION_NEEDS_YOU)
          .length,
  debugLabel: "needingYou",
);
