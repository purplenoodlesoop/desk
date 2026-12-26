import "package:desk/app/when.dart";
import "package:desk/claude/model/pulse.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";

extension RunWords on Run {
  bool get live => status == RunStatus.RUN_STATUS_RUNNING;

  String get noun => switch (kind) {
    RunKind.RUN_KIND_AGENT => "agent",
    RunKind.RUN_KIND_SHELL => "shell",
    RunKind.RUN_KIND_MONITOR => "monitor",
    RunKind.RUN_KIND_WORKFLOW => "workflow",
    RunKind.RUN_KIND_UNSPECIFIED || RunKind.RUN_KIND_OTHER => "task",
  };

  String get title => switch (kind) {
    RunKind.RUN_KIND_SHELL when command.isNotEmpty => command,
    _ when description.isNotEmpty => description,
    RunKind.RUN_KIND_UNSPECIFIED ||
    RunKind.RUN_KIND_AGENT ||
    RunKind.RUN_KIND_SHELL ||
    RunKind.RUN_KIND_MONITOR ||
    RunKind.RUN_KIND_WORKFLOW ||
    RunKind.RUN_KIND_OTHER => command,
  };

  String get label => kind == RunKind.RUN_KIND_AGENT
      ? (agentType.isEmpty ? "agent" : agentType)
      : noun;

  String get doing => live && lastTool.isNotEmpty
      ? (lastSummary.isEmpty ? lastTool : "$lastTool $lastSummary")
      : "";

  String get outcome => switch (status) {
    RunStatus.RUN_STATUS_COMPLETED => "Done",
    RunStatus.RUN_STATUS_FAILED => "Failed",
    RunStatus.RUN_STATUS_STOPPED => "Stopped",
    RunStatus.RUN_STATUS_UNSPECIFIED || RunStatus.RUN_STATUS_RUNNING => "",
  };

  Duration took(DateTime now) {
    final start = startedAt.time;
    final end = endedAt.time ?? now;
    return start == null ? Duration.zero : end.difference(start);
  }

  String stats(DateTime now) => [
    if (!live) outcome,
    if (toolUses == 1)
      "1 tool use"
    else if (toolUses > 1)
      "$toolUses tool uses",
    if (tokens > 0) "${tokens.toInt().tokens} tokens",
    took(now).elapsed,
  ].join(" · ");
}

extension RunCounts on Iterable<Run> {
  String get counted {
    final running = where((run) => run.live).toList();
    if (running.isEmpty) {
      return "$length finished";
    }
    final nouns = <String, int>{};
    for (final run in running) {
      nouns[run.noun] = (nouns[run.noun] ?? 0) + 1;
    }
    return nouns.entries
        .map(
          (entry) =>
              "${entry.value} ${entry.key}${entry.value == 1 ? "" : "s"}",
        )
        .join(" · ");
  }
}

extension AgentUsageWords on AgentUsage {
  String get words => [
    if (toolUses == 1)
      "1 tool use"
    else if (toolUses > 1)
      "$toolUses tool uses",
    if (tokens > 0) "${tokens.toInt().tokens} tokens",
    if (durationMs > 0) Duration(milliseconds: durationMs.toInt()).elapsed,
  ].join(" · ");
}
