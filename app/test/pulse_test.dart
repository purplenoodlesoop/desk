import "package:desk/claude/model/pulse.dart";
import "package:desk/claude/model/runs.dart";
import "package:desk/claude/widget/spinner.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:flutter_test/flutter_test.dart";

void main() {
  test("elapsed and tokens read as Claude Code writes them", () {
    expect([12, 64, 3720].map((s) => Duration(seconds: s).elapsed), [
      "12s",
      "1m 04s",
      "1h 02m",
    ]);
    expect([345, 1234, 98765, 123456].map((n) => n.tokens), [
      "345",
      "1.2k",
      "98.8k",
      "123k",
    ]);
  });

  test("the spinner runs forward then back, one frame per step", () {
    final frames = [
      for (var step = 0; step < 20; step++)
        Spinner.frameAt(Duration(milliseconds: step * 120)),
    ];
    expect(frames.take(10).join(), "·✢✳✶✻✽✻✶✳✢");
    expect(frames.skip(10).join(), frames.take(10).join());
  });

  test("the line says Thinking only while the model thinks", () {
    for (final phase in Phase.values) {
      final verb = Liveness(phase: phase, tool: "Bash").verb;
      expect(verb == "Thinking…", phase == Phase.PHASE_THINKING);
    }
    expect(Liveness(phase: Phase.PHASE_TOOL, tool: "Read").verb, "Reading…");
    expect(
      Liveness(phase: Phase.PHASE_TOOL, tool: "Bash", runningTools: 3).verb,
      "Running 3 tools…",
    );
  });

  test("runs are counted by kind while they run", () {
    Run run(RunKind kind, RunStatus status) => Run(kind: kind, status: status);
    expect(
      [
        run(RunKind.RUN_KIND_AGENT, RunStatus.RUN_STATUS_RUNNING),
        run(RunKind.RUN_KIND_AGENT, RunStatus.RUN_STATUS_RUNNING),
        run(RunKind.RUN_KIND_SHELL, RunStatus.RUN_STATUS_RUNNING),
        run(RunKind.RUN_KIND_AGENT, RunStatus.RUN_STATUS_COMPLETED),
      ].counted,
      "2 agents · 1 shell",
    );
    expect(
      [run(RunKind.RUN_KIND_SHELL, RunStatus.RUN_STATUS_FAILED)].counted,
      "1 finished",
    );
  });
}
