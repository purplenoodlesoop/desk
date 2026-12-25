import "package:desk/app/when.dart";
import "package:desk/gen/desk/v1/status.pb.dart";

/// What the owner is told of a machine's Claude Code, in a notification and
/// in the line at the top alike.
extension ClaudeNewsWords on ClaudeNews {
  String title(String machine) => switch (kind) {
    ClaudeNewsKind.CLAUDE_NEWS_KIND_UNCHECKED =>
      "Claude Code on $machine is not checked",
    ClaudeNewsKind.CLAUDE_NEWS_KIND_TRIAL =>
      "Trial: Claude Code has changed on $machine",
    _ => "Claude Code has changed on $machine",
  };

  String get body {
    final all = findings.join(" ");
    return switch (kind) {
      ClaudeNewsKind.CLAUDE_NEWS_KIND_UNCHECKED =>
        "Version $version could not be checked for a day: $all",
      ClaudeNewsKind.CLAUDE_NEWS_KIND_TRIAL =>
        "Nothing has changed, this only shows how it looks. $all",
      _ => "Version $version does something else than desk needs. $all",
    };
  }
}

/// The last check in a line, so that silence can be told from a check that
/// never ran.
extension ClaudeCheckWords on ClaudeCheck {
  String line(DateTime now) {
    final at = checkedAt.time;
    final how = isAsExpected ? "as expected" : "not as expected";
    final last = at == null
        ? "Not checked with Claude Code yet"
        : "Checked with Claude Code $version, ${at.sent(now)}: $how";
    return switch ((waitingVersion, waitingFor)) {
      ("", _) => last,
      (final next, "") => "$last · $next is being checked",
      (final next, final why) => "$last · $next waits to be checked: $why",
    };
  }
}
