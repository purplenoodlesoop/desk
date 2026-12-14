import "package:desk/app/when.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:freezed_annotation/freezed_annotation.dart";

part "pulse.freezed.dart";

@freezed
sealed class Pulse with _$Pulse {
  const Pulse._();

  const factory Pulse.quiet() = Quiet;
  const factory Pulse.waiting() = Waiting;
  const factory Pulse.running({
    required Liveness liveness,
    required String task,
    required int background,
  }) = Running;
  const factory Pulse.busy({
    required int count,
    required bool agents,
    required String first,
  }) = Busy;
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
      return Pulse.running(
        liveness: liveness,
        task:
            tasks
                .where(
                  (task) =>
                      task.status == TaskStatus.TASK_STATUS_IN_PROGRESS &&
                      task.activeForm.isNotEmpty,
                )
                .firstOrNull
                ?.activeForm ??
            "",
        background: background.length,
      );
    }
    if (background.isNotEmpty) {
      return Pulse.busy(
        count: background.length,
        agents: background.every((task) => task.kind.endsWith("agent")),
        first: background.first.description,
      );
    }
    return const Pulse.quiet();
  }
}

extension RunningWords on Running {
  String get verb {
    if (task.isNotEmpty) {
      return task.endsWith("…") ? task : "$task…";
    }
    return switch (liveness.phase) {
      Phase.PHASE_STARTING => "Starting…",
      Phase.PHASE_THINKING => "Thinking…",
      Phase.PHASE_RESPONDING => "Writing…",
      Phase.PHASE_TOOL =>
        liveness.tool.isEmpty ? "Running…" : "Running ${liveness.tool}…",
      Phase.PHASE_COMPACTING => "Compacting…",
      _ => "Working…",
    };
  }

  String get detail => task.isEmpty && liveness.phase == Phase.PHASE_TOOL
      ? liveness.toolSummary
      : "";

  String meta(DateTime now) {
    final started = liveness.turnStartedAt.time;
    final tokens = liveness.outputTokens.toInt();
    final agents = liveness.runningSubagents;
    return [
      if (started != null) now.difference(started).elapsed,
      if (tokens > 0) "↓ ${tokens.tokens} tokens",
      if (agents == 1) "1 agent",
      if (agents > 1) "$agents agents",
      if (background > 0) "$background background",
      "esc to interrupt",
    ].join(" · ");
  }
}

extension BusyWords on Busy {
  String get words {
    final noun = agents ? "agent" : "task";
    final counted = count == 1
        ? "1 background $noun"
        : "$count background ${noun}s";
    return first.isEmpty ? counted : "$counted · $first";
  }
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
