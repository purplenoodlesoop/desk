import assert from "node:assert/strict";
import { mkdtemp, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { test } from "node:test";
import { Phase, RunKind, RunStatus, type ClaudeTabState, type Item } from "../src/gen/desk/v1/claude_pb.js";
import { initMessage, resultMessage, sdkMessage, settle, type FakeProcess } from "./fake-sdk.ts";
import { harness } from "./session-harness.ts";

const sessionId = "8f0c2d1e-0000-4000-8000-000000000001";

const base = { session_id: sessionId, uuid: crypto.randomUUID() };

const stream = (event: object, parent: string | null = null): object => ({ type: "stream_event", event, parent_tool_use_id: parent, ...base });

const messageStart = (id: string): object =>
  stream({ type: "message_start", message: { id, type: "message", role: "assistant", content: [], model: "claude-test", usage: { input_tokens: 10, output_tokens: 1 } } });

const blockStart = (index: number, block: object): object => stream({ type: "content_block_start", index, content_block: block });

const delta = (index: number, value: object): object => stream({ type: "content_block_delta", index, delta: value });

const assistant = (id: string, content: readonly object[], parent: string | null = null): object => ({
  type: "assistant",
  message: { id, type: "message", role: "assistant", content, model: "claude-test" },
  parent_tool_use_id: parent,
  ...base,
});

const toolUse = (id: string, name: string, input: object): object => ({ type: "tool_use", id, name, input });

const toolResult = (toolUseId: string, text: string, structured?: object, parent: string | null = null): object => ({
  type: "user",
  message: { role: "user", content: [{ type: "tool_result", tool_use_id: toolUseId, content: text }] },
  parent_tool_use_id: parent,
  tool_use_result: structured,
  ...base,
  uuid: crypto.randomUUID(),
});

const system = (subtype: string, fields: object): object => ({ type: "system", subtype, ...fields, ...base });

type Opened = {
  readonly process: FakeProcess;
  readonly state: () => ClaudeTabState;
  readonly send: (text: string) => Promise<string>;
  readonly output: (runId: string) => Promise<{ readonly text: string }>;
  readonly items: () => readonly Item[];
};

const opened = async (): Promise<Opened> => {
  const { session, processes } = harness({});
  await session.send("go", [], false);
  const [process] = processes;
  assert.ok(process !== undefined);
  process.emit(initMessage(sessionId, "none"));
  await settle();
  return { process, state: session.state, send: (text) => session.send(text, [], false), output: session.readRunOutput, items: session.items };
};

const play = async (process: FakeProcess, messages: readonly object[]): Promise<void> => {
  for (const message of messages) {
    process.emit(sdkMessage(message));
  }
  await settle();
};

await test("the phase follows thinking, then the tool that runs, then the wait for the model, then writing, and a retry says so", async () => {
  const { process, state } = await opened();
  await play(process, [messageStart("m1"), blockStart(0, { type: "thinking", thinking: "" }), delta(0, { type: "thinking_delta", thinking: "Weighing **the fold**\nChecking the tests" })]);
  assert.equal(state().liveness?.phase, Phase.THINKING);
  assert.equal(state().liveness?.thought, "Checking the tests");

  await play(process, [blockStart(1, { type: "tool_use", id: "toolu_1", name: "Bash", input: {} }), delta(1, { type: "input_json_delta", partial_json: '{"command":"npm test"}' })]);
  assert.equal(state().liveness?.phase, Phase.TOOL);
  assert.equal(state().liveness?.tool, "Bash");

  await play(process, [assistant("m1", [toolUse("toolu_1", "Bash", { command: "npm test", description: "Run the tests" })])]);
  assert.equal(state().liveness?.toolSummary, "npm test");
  assert.equal(state().liveness?.runningTools, 1);
  assert.ok((state().liveness?.outputTokens ?? 0n) > 0n);

  await play(process, [toolResult("toolu_1", "ok")]);
  assert.equal(state().liveness?.phase, Phase.REQUESTING);
  assert.equal(state().liveness?.runningTools, 0);

  await play(process, [system("api_retry", { attempt: 2, max_retries: 10, retry_delay_ms: 4000, error_status: 529, error: "overloaded" })]);
  assert.equal(state().liveness?.phase, Phase.RETRYING);
  assert.equal(state().liveness?.retry?.attempt, 2);
  assert.equal(state().liveness?.retry?.httpStatus, 529);

  await play(process, [messageStart("m2"), blockStart(0, { type: "text", text: "" }), delta(0, { type: "text_delta", text: "All green." })]);
  assert.equal(state().liveness?.phase, Phase.RESPONDING);
  assert.equal(state().liveness?.retry, undefined);

  await play(process, [resultMessage(sessionId)]);
  assert.equal(state().liveness, undefined);
});

await test("a subagent shows its type, what it runs now, its tool count and tokens, and its usage stays on the Agent call when it ends", async () => {
  const { process, state, items } = await opened();
  await play(process, [
    messageStart("m1"),
    assistant("m1", [toolUse("toolu_a", "Agent", { description: "Find the fold", subagent_type: "Explore", prompt: "Find where liveness is folded" })]),
  ]);
  assert.equal(state().liveness?.tool, "Agent");
  assert.equal(state().liveness?.toolSummary, "Find the fold");
  assert.equal(state().runs.length, 1);

  await play(process, [
    system("task_started", { task_id: "a1", tool_use_id: "toolu_a", description: "Find the fold", subagent_type: "Explore", task_type: "local_agent", is_backgrounded: false }),
    assistant("s1", [toolUse("toolu_s1", "Read", { file_path: "backend/src/claude/liveness.ts" })], "toolu_a"),
    system("task_progress", { task_id: "a1", tool_use_id: "toolu_a", description: "Find the fold", usage: { total_tokens: 1200, tool_uses: 1, duration_ms: 3000 }, last_tool_name: "Read" }),
  ]);
  const [run] = state().runs;
  assert.equal(state().runs.length, 1);
  assert.equal(run?.id, "a1");
  assert.equal(run?.kind, RunKind.AGENT);
  assert.equal(run?.agentType, "Explore");
  assert.equal(run?.status, RunStatus.RUNNING);
  assert.equal(run?.lastTool, "Read");
  assert.equal(run?.lastSummary, "backend/src/claude/liveness.ts");
  assert.equal(run?.tokens, 1200n);
  assert.equal(run?.toolUses, 1);
  assert.equal(state().liveness?.runningSubagents, 1);
  assert.equal(state().liveness?.phase, Phase.TOOL);

  await play(process, [
    toolResult("toolu_a", "Found it in liveness.ts", { status: "completed", totalToolUseCount: 3, totalTokens: 5000, totalDurationMs: 9000 }),
  ]);
  assert.equal(state().runs[0]?.status, RunStatus.COMPLETED);
  assert.equal(state().runs[0]?.toolUses, 3);
  const call = items().find((item) => item.id === "toolu_a")?.content;
  assert.equal(call?.case === "toolCall" ? call.value.agent?.tokens : undefined, 5000n);
  assert.equal(state().liveness?.runningSubagents, 0);
  assert.equal(state().liveness?.phase, Phase.REQUESTING);
});

await test("a background shell is listed with its command and output while it runs past the turn, ends on its notice, and drops off at the next message", async () => {
  const { process, state, send, output: read } = await opened();
  const output = join(await mkdtemp(join(tmpdir(), "desk-run-")), "b1.output");
  await writeFile(output, "listening on :5173\n");
  await play(process, [
    messageStart("m1"),
    assistant("m1", [toolUse("toolu_b", "Bash", { command: "npm run dev", description: "Start the dev server", run_in_background: true })]),
    system("task_started", { task_id: "b1", tool_use_id: "toolu_b", description: "Start the dev server", task_type: "local_bash", is_backgrounded: true }),
    toolResult("toolu_b", "Command running in background with ID: b1", { stdout: "", stderr: "", interrupted: false, backgroundTaskId: "b1", backgroundOutputPath: output }),
    system("background_tasks_changed", { tasks: [{ task_id: "b1", task_type: "local_bash", description: "Start the dev server" }] }),
    resultMessage(sessionId),
  ]);
  const [run] = state().runs;
  assert.equal(run?.kind, RunKind.SHELL);
  assert.equal(run?.command, "npm run dev");
  assert.equal(run?.status, RunStatus.RUNNING);
  assert.equal(run?.background, true);
  assert.equal(run?.hasOutput, true);
  assert.equal(state().liveness, undefined);
  assert.equal(state().background.length, 1);
  assert.equal((await read("b1")).text, "listening on :5173\n");

  await play(process, [
    system("task_notification", { task_id: "b1", tool_use_id: "toolu_b", status: "failed", output_file: output, summary: "Exited with code 1" }),
    system("background_tasks_changed", { tasks: [] }),
  ]);
  assert.equal(state().runs[0]?.status, RunStatus.FAILED);
  assert.equal(state().runs[0]?.summary, "Exited with code 1");

  await send("next");
  assert.equal(state().runs.length, 0);
});

await test("an ambient task never shows as a run", async () => {
  const { process, state } = await opened();
  await play(process, [
    system("task_started", { task_id: "w1", description: "watch", task_type: "monitor", ambient: true }),
    system("background_tasks_changed", { tasks: [{ task_id: "w1", task_type: "monitor", description: "watch", ambient: true }] }),
  ]);
  assert.equal(state().runs.length, 0);
});
