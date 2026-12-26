import "package:desk/app/when.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/keyboard/model/key_hints.dart";
import "package:freezed_annotation/freezed_annotation.dart";

part "pulse.freezed.dart";

@freezed
sealed class Pulse with _$Pulse {
  const Pulse._();

  const factory Pulse.quiet() = Quiet;
  const factory Pulse.waiting() = Waiting;
  const factory Pulse.running({required Liveness liveness}) = Running;
}

extension StatePulse on ClaudeTabState {
  Pulse get pulse {
    if (failure.isNotEmpty) {
      return const Pulse.quiet();
    }
    if (turn == TurnState.TURN_STATE_WAITING_FOR_YOU) {
      return const Pulse.waiting();
    }
    if (hasLiveness() ||
        turn == TurnState.TURN_STATE_WORKING ||
        turn == TurnState.TURN_STATE_STARTING) {
      return Pulse.running(liveness: liveness);
    }
    return const Pulse.quiet();
  }
}

extension LivenessWords on Liveness {
  String get verb => switch (phase) {
    Phase.PHASE_STARTING => "Starting…",
    Phase.PHASE_REQUESTING => "Working…",
    Phase.PHASE_THINKING => "Thinking…",
    Phase.PHASE_RESPONDING => "Writing…",
    Phase.PHASE_TOOL =>
      runningTools > 1 ? "Running $runningTools tools…" : tool.toolVerb,
    Phase.PHASE_COMPACTING => "Compacting conversation…",
    Phase.PHASE_RETRYING => "Retrying…",
    Phase.PHASE_UNSPECIFIED => "Working…",
  };

  String detail(DateTime now) => switch (phase) {
    Phase.PHASE_TOOL => toolSummary,
    Phase.PHASE_RETRYING => retry.words(now),
    Phase.PHASE_UNSPECIFIED ||
    Phase.PHASE_STARTING ||
    Phase.PHASE_THINKING ||
    Phase.PHASE_RESPONDING ||
    Phase.PHASE_COMPACTING ||
    Phase.PHASE_REQUESTING => "",
  };

  String meta(DateTime now) {
    final started = turnStartedAt.time;
    final tokens = outputTokens.toInt();
    return [
      if (started != null) now.difference(started).elapsed,
      if (tokens > 0) "↓ ${tokens.tokens} tokens",
      if (KeyHints.shown) "esc to interrupt",
    ].join(" · ");
  }
}

extension RetryWords on Retry {
  String words(DateTime now) {
    final next = nextAt.time;
    final wait = next == null
        ? 0
        : (next.difference(now).inMilliseconds / 1000).ceil();
    return [
      if (error.isNotEmpty && httpStatus > 0)
        "${error.replaceAll("_", " ")} ($httpStatus)"
      else if (error.isNotEmpty)
        error.replaceAll("_", " "),
      if (maxAttempts > 0) "attempt $attempt/$maxAttempts",
      if (wait > 0) "in ${wait}s",
    ].join(" · ");
  }
}

extension ToolVerb on String {
  String get toolVerb => switch (this) {
    "" || "Bash" || "BashOutput" => "Running…",
    "Read" || "NotebookRead" => "Reading…",
    "Write" => "Writing…",
    "Edit" || "MultiEdit" || "NotebookEdit" => "Editing…",
    "Grep" || "Glob" || "ToolSearch" => "Searching…",
    "WebFetch" => "Fetching…",
    "WebSearch" => "Searching the web…",
    "Agent" || "Task" => "Agent…",
    _ when startsWith("mcp__") => "Running ${split("__").skip(1).join(" ")}…",
    _ => "Running $this…",
  };
}

extension Elapsed on Duration {
  String get elapsed {
    final seconds = inSeconds < 0 ? 0 : inSeconds;
    final s = (seconds % 60).toString().padLeft(2, "0");
    final m = (seconds ~/ 60 % 60).toString().padLeft(2, "0");
    return switch (seconds) {
      < 60 => "${seconds}s",
      < 3600 => "${seconds ~/ 60}m ${s}s",
      _ => "${seconds ~/ 3600}h ${m}m",
    };
  }
}

extension Tokens on int {
  String get tokens => switch (this) {
    < 1000 => "$this",
    < 100000 => "${(this / 1000).toStringAsFixed(1)}k",
    < 1000000 => "${this ~/ 1000}k",
    _ => "${(this / 1000000).toStringAsFixed(1)}m",
  };
}
