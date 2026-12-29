import "package:desk/gen/desk/v1/claude.pb.dart";

final _output = RegExp(
  r"^\s*<local-command-(stdout|stderr)>(.*)</local-command-\1>\s*$",
  dotAll: true,
);

extension Printed on Item {
  /// What a command of Claude Code itself, such as /cost, has printed. It
  /// stands among the owner's messages, and they never wrote it.
  String? get printed => switch (content) {
    ItemContentUserText(:final userText) =>
      _output.firstMatch(userText)?.group(2)?.trim(),
    _ => null,
  };
}
