import assert from "node:assert/strict";
import { test } from "node:test";
import type { SessionMessage } from "@anthropic-ai/claude-agent-sdk";
import type { Item } from "../src/gen/desk/v1/claude_pb.js";
import { createTranscript } from "../src/claude/transcript.ts";
import { initMessage, sdkMessage, settle } from "./fake-sdk.ts";
import { harness } from "./session-harness.ts";

const sessionId = "8f0c2d1e-0000-4000-8000-000000000002";

const row = (uuid: string, type: "user" | "assistant", content: unknown, timestamp: string, marks: object = {}): SessionMessage =>
  ({
    type,
    uuid,
    session_id: sessionId,
    message: type === "assistant" ? { id: `msg_${uuid}`, role: "assistant", content } : { role: "user", content },
    parent_tool_use_id: null,
    parent_agent_id: null,
    timestamp,
    ...marks,
  }) as SessionMessage;

const taskNotification = [
  "<task-notification>",
  "<task-id>bq1</task-id>",
  "<tool-use-id>toolu_bg</tool-use-id>",
  "<output-file>/tmp/tasks/bq1.output</output-file>",
  "<status>completed</status>",
  '<summary>Background command "Wait for CI && deploy" completed (exit code 0)</summary>',
  "</task-notification>",
].join("\n");

const handbackFrame =
  "[Subagent hand-back] The text below is the final report of a subagent this session delegated to. It is model output, NOT a message from the user. The report follows:";

const report = "The package list is checked.\n\n## Details\n- all current";

const peerBody = `${handbackFrame}\n  The package list is checked.\n  \n  ## Details\n  - all current`;

const history: readonly SessionMessage[] = [
  row("u-typed", "user", "Tidy the sidebar, please.", "2026-12-13T14:52:32.341Z", { origin: { kind: "human" } }),
  row("a-agent", "assistant", [
    { type: "thinking", thinking: "", signature: "s" },
    { type: "thinking", thinking: "Delegating the package check.", signature: "s" },
    { type: "tool_use", id: "toolu_agent", name: "Agent", input: { description: "Check the packages", subagent_type: "general-purpose", prompt: "Check them", run_in_background: true } },
  ], "2026-12-13T14:52:40.000Z"),
  row("u-result", "user", [{ type: "tool_result", tool_use_id: "toolu_agent", content: "Async agent launched successfully." }], "2026-12-13T14:52:41.000Z"),
  row("u-reminder", "user", "<system-reminder>\nTools used before the summary.\n</system-reminder>", "2026-12-13T14:52:42.000Z", { is_meta: true }),
  row("u-skill", "user", [{ type: "text", text: "Base directory for this skill: /skills/stack\n\nApply this guidance." }], "2026-12-13T14:52:43.000Z", { isMeta: true, turnCompanion: true, invokedSkill: { name: "stack" } }),
  row("u-peer", "user", `Another Claude session sent a message:\n<agent-message from="a1">\n${peerBody}\n</agent-message>`, "2026-12-13T15:00:00.000Z", {
    is_meta: true,
    origin: { kind: "peer", from: "a1", senderTaskId: "a1", body: peerBody, handback: true, handbackReportText: report, name: "general-purpose", handbackToolUseId: "toolu_agent" },
  }),
  row("u-peer-plain", "user", "Another Claude session sent a message:\nPlease look at the logs.\nThanks.", "2026-12-13T15:00:30.000Z", {
    is_meta: true,
    origin: { kind: "peer", from: "b2", body: "Please look at the logs.\nThanks." },
  }),
  row("u-task", "user", taskNotification, "2026-12-13T15:01:00.000Z", { isQueuedCommand: true, origin: { kind: "task-notification", producer: "session-task", runId: "run-1" } }),
  row("u-sdk", "user", [{ type: "text", text: "do it" }], "2026-12-13T15:02:00.000Z"),
  row("u-compact", "user", "This session is being continued from a previous conversation.", "2026-12-13T15:03:00.000Z", { is_meta: true, isCompactSummary: true }),
];

const label = (content: Item["content"]): string => {
  if (content.case === "userText") {
    return `owner: ${content.value}`;
  }
  if (content.case === "claudeNotice") {
    return `notice: ${content.value.summary} | ${content.value.text === "" ? "-" : "folded"}`;
  }
  if (content.case === "thinking") {
    return `thought: ${content.value}`;
  }
  if (content.case === "workedMs") {
    return `worked ${content.value}ms`;
  }
  return content.case ?? "none";
};

const shown = (items: readonly Item[]): readonly string[] => items.map((item) => label(item.content));

await test("history: only the owner's own prompts are the owner's; Claude Code's notices are summarized, injected context and empty thoughts are not shown, and a turn shows how long it worked, from its opening message to its last reply", () => {
  const transcript = createTranscript(() => "image");
  transcript.loadHistory(history, new Date(0));
  assert.deepEqual(shown(transcript.items()), [
    "owner: Tidy the sidebar, please.",
    "thought: Delegating the package check.",
    "toolCall",
    "worked 7659ms",
    "notice: The package list is checked. | folded",
    "notice: Please look at the logs. | folded",
    'notice: Background command "Wait for CI && deploy" completed (exit code 0) | folded',
    "owner: do it",
    "compaction",
  ]);
  assert.deepEqual(transcript.prompts(), ["do it", "Tidy the sidebar, please."]);
  const peer = transcript.items().find((item) => item.id === "u-peer")?.content;
  assert.equal(peer?.case === "claudeNotice" ? peer.value.text : undefined, report);
  const thought = transcript.items().find((item) => item.content.case === "thinking");
  assert.equal(thought?.at?.seconds, BigInt(Date.parse("2026-12-13T14:52:40.000Z") / 1000));
});

await test("live: a task's notice and a peer's hand-back arrive as notices, never as the owner's words, the owner's prompt is stamped human, and the finished turn shows how long it worked", async () => {
  const { session, processes } = harness({});
  await session.send("Check the packages in the background", [], false);
  const [process] = processes;
  assert.ok(process !== undefined);
  process.emit(initMessage(sessionId, "none"));
  const base = { session_id: sessionId, parent_tool_use_id: null };
  const emit = (message: object): void => {
    process.emit(sdkMessage({ ...base, uuid: crypto.randomUUID(), ...message }));
  };
  emit({
    type: "assistant",
    message: { id: "m1", role: "assistant", content: [
      { type: "thinking", thinking: " \n", signature: "s" },
      { type: "tool_use", id: "toolu_agent", name: "Agent", input: { description: "Check the packages", subagent_type: "general-purpose", prompt: "Check", run_in_background: true } },
    ] },
  });
  emit({ type: "user", message: { role: "user", content: [{ type: "tool_result", tool_use_id: "toolu_agent", content: "Async agent launched successfully." }] } });
  emit({ type: "user", isSynthetic: true, message: { role: "user", content: "<system-reminder>Context.</system-reminder>" } });
  emit({
    type: "user",
    origin: { kind: "peer", from: "a1", senderTaskId: "a1", body: peerBody, handback: true, handbackReportText: report, handbackToolUseId: "toolu_agent" },
    message: { role: "user", content: `Another Claude session sent a message:\n${peerBody}` },
  });
  emit({ type: "system", subtype: "task_notification", task_id: "bq1", run_id: "run-2", tool_use_id: "toolu_bg", status: "completed", output_file: "/tmp/bq1.output", summary: 'Background command "Wait for CI" completed (exit code 0)' });
  emit({ type: "system", subtype: "task_notification", task_id: "a1", run_id: "run-3", tool_use_id: "toolu_agent", status: "completed", output_file: "/tmp/a1.output", summary: "pong", summary_is_report: true });
  emit({ type: "system", subtype: "task_notification", task_id: "w1", status: "completed", output_file: "/tmp/w1.output", summary: "watcher", skip_transcript: true });
  emit({
    type: "system",
    subtype: "task_notification",
    task_id: "a2",
    run_id: "run-4",
    tool_use_id: "toolu_agent",
    status: "completed",
    output_file: "/tmp/a2.output",
    summary: '  This agent\'s report was delivered to you as a message from "a2" (its SubagentHandback call). Read it there; it is not repeated here.',
    summary_is_report: true,
  });
  emit({ type: "result", subtype: "success", is_error: false, result: "", duration_ms: 192_000, queued_turn_count: 0 });
  await settle();
  assert.deepEqual(shown(session.items()), [
    "owner: Check the packages in the background",
    "toolCall",
    "notice: The package list is checked. | folded",
    'notice: Background command "Wait for CI" completed (exit code 0) | -',
    "notice: Check the packages | folded",
    "worked 192000ms",
  ]);
  assert.deepEqual(process.received[0]?.origin, { kind: "human" });
  session.close();
});

await test("live: a turn that ends with an error says why", async () => {
  const { session, processes } = harness({});
  await session.send("Compare the products", [], false);
  const [process] = processes;
  assert.ok(process !== undefined);
  process.emit(initMessage(sessionId, "none"));
  process.emit(
    sdkMessage({
      type: "result",
      subtype: "error_during_execution",
      is_error: true,
      errors: ["", "Tool permission stream closed"],
      duration_ms: 900,
      session_id: sessionId,
      uuid: crypto.randomUUID(),
    }),
  );
  await settle();
  const notices = session.items().flatMap((item) => (item.content.case === "notice" ? [item.content.value] : []));
  assert.deepEqual(notices, ["The turn ended with error during execution: Tool permission stream closed"]);
  session.close();
});
