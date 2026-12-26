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
    ClaudeNewsKind.CLAUDE_NEWS_KIND_UNSPECIFIED ||
    ClaudeNewsKind.CLAUDE_NEWS_KIND_DIFFERENT =>
      "Claude Code has changed on $machine",
  };

  String get body {
    final all = findings.join("; ");
    return switch (kind) {
      ClaudeNewsKind.CLAUDE_NEWS_KIND_UNCHECKED =>
        "Claude Code $version couldn't be checked for a day: $all.",
      ClaudeNewsKind.CLAUDE_NEWS_KIND_TRIAL =>
        "Nothing has changed, this only shows what it would look like: $all.",
      ClaudeNewsKind.CLAUDE_NEWS_KIND_UNSPECIFIED ||
      ClaudeNewsKind.CLAUDE_NEWS_KIND_DIFFERENT =>
        "Claude Code $version no longer does something desk relies on: $all.",
    };
  }
}

/// The last check in a line, so that silence can be told from a check that
/// never ran.
extension ClaudeCheckWords on ClaudeCheck {
  String line(DateTime now) {
    final at = checkedAt.time;
    final how = isAsExpected ? "as expected" : "something changed";
    final last = at == null
        ? "Claude Code not checked yet"
        : "Claude Code $version checked ${at.sent(now)}: $how";
    return switch ((waitingVersion, waitingFor)) {
      ("", _) => last,
      (final next, "") => "$last · $next is being checked",
      (final next, final why) => "$last · $next still to be checked: $why",
    };
  }
}
