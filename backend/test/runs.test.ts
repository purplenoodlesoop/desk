import assert from "node:assert/strict";
import { test } from "node:test";
import fc from "fast-check";
import * as runs from "../src/claude/runs.ts";

const now = new Date(0);

/* One background subagent as Claude Code reports it: by its Agent tool call,
   in the live background list (task id only), and in task_started (both). */
const reports: readonly ((current: runs.Runs) => runs.Runs)[] = [
  (current) =>
    runs.agentCalled(current, "toolu_1", { description: "Review header", agentType: "general-purpose", background: true }, now),
  (current) =>
    runs.backgroundChanged(
      current,
      [{ task_id: "task_1", task_type: "local_agent", subagent_type: "general-purpose", description: "Review header" }],
      now,
    ),
  (current) =>
    runs.started(
      current,
      {
        task_id: "task_1",
        tool_use_id: "toolu_1",
        description: "Review header",
        subagent_type: "general-purpose",
        is_backgrounded: true,
        task_type: "local_agent",
      },
      "",
      now,
    ),
];

await test("a subagent is one run whatever order its reports arrive in", () => {
  fc.assert(
    fc.property(fc.shuffledSubarray([...reports], { minLength: 3, maxLength: 3 }), (order) => {
      const folded = runs.progressed(
        order.reduce<runs.Runs>((current, report) => report(current), []),
        { task_id: "task_1", description: "Review header", usage: { total_tokens: 900, tool_uses: 7 } },
      );
      const listed = runs.shown(folded);
      assert.equal(listed.length, 1);
      assert.equal(listed[0]?.toolUses, 7);
      assert.equal(runs.running(folded, "agent"), 1);
    }),
  );
});

await test("a subagent's foreground command is its current tool, not a run of its own", () => {
  const withAgent = reports.reduce<runs.Runs>((current, report) => report(current), []);
  const withCommand = runs.started(
    withAgent,
    { task_id: "bash_1", description: "Run tests", is_backgrounded: false, parent_task_id: "task_1", task_type: "local_bash" },
    "flutter test",
    now,
  );
  assert.deepEqual(
    runs.shown(withCommand).map((run) => run.kind),
    ["agent"],
  );
  assert.equal(runs.running(withCommand, "shell"), 0);
  const backgrounded = runs.updated(withCommand, "bash_1", { is_backgrounded: true }, now);
  assert.equal(runs.running(backgrounded, "shell"), 1);
});
