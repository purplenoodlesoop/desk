import assert from "node:assert/strict";
import { test } from "node:test";
import { randomUUID } from "node:crypto";
import type { AccountInfo, SessionMessage } from "@anthropic-ai/claude-agent-sdk";
import type { BindingPatch } from "../src/claude/session.ts";
import fc from "fast-check";
import { cleanEnvironment, scrubbed } from "../src/gate/environment.ts";
import { initMessage, resultMessage, sdkMessage, settle } from "./fake-sdk.ts";
import { claudePath, freshBinding, harness, type Harness } from "./session-harness.ts";

const maybe = <T>(arbitrary: fc.Arbitrary<T>): fc.Arbitrary<T | undefined> => fc.option(arbitrary, { nil: undefined });

await test("every session is opened with the installed claude, every setting source, the claude.ai login, the cleaned environment, and Opus 5.6 at high effort in auto mode unless others were chosen", async () => {
  await fc.assert(
    fc.asyncProperty(
      maybe(fc.uuid()),
      maybe(fc.constantFrom("default", "acceptEdits", "plan", "auto")),
      maybe(fc.constantFrom("opus", "sonnet")),
      maybe(fc.constantFrom("low", "high", "max")),
      fc.dictionary(fc.oneof(fc.constantFrom(...scrubbed), fc.stringMatching(/^[A-Z][A-Z_]{0,12}$/u)), fc.string()),
      async (sessionId, permissionMode, model, effort, rawEnv) => {
        const { session, processes, cwd } = harness({
          binding: { ...freshBinding, sessionId, permissionMode, model, effort },
          env: cleanEnvironment(rawEnv),
        });
        await session.send("hello", [], false);
        const [opened] = processes;
        assert.ok(opened !== undefined);
        const { options } = opened;
        assert.equal(options.pathToClaudeCodeExecutable, claudePath);
        assert.deepEqual(options.settingSources, ["user", "project", "local"]);
        assert.deepEqual(options.settings, { forceLoginMethod: "claudeai" });
        assert.equal(options.includePartialMessages, true);
        assert.equal(typeof options.canUseTool, "function");
        assert.equal(options.cwd, cwd);
        assert.equal(options.resume, sessionId);
        assert.equal(options.permissionMode, permissionMode ?? "auto");
        assert.equal(options.model, model ?? "claude-opus-5-6");
        assert.equal(options.effort, effort ?? "high");
        assert.equal(options.env?.["CLAUDE_AGENT_SDK_CLIENT_APP"], "desk/0.1.0");
        for (const name of scrubbed) {
          assert.equal(options.env?.[name], undefined);
        }
        session.close();
      },
    ),
    { numRuns: 100 },
  );
});

await test("a tab that has not run a turn yet shows its model and context once it opens", async () => {
  const { session } = harness({});
  session.ensureStarted();
  await settle();
  const state = session.state();
  assert.equal(state.model, "claude-opus-5-5");
  assert.equal(state.context?.maxTokens, 100n);
  session.close();
});

await test("nothing is sent unless the account is a first-party subscription, and a later init with an API key stops the process", async () => {
  const account: fc.Arbitrary<AccountInfo> = fc.record(
    {
      apiProvider: fc.constantFrom("firstParty", "bedrock", "vertex", "gateway"),
      subscriptionType: fc.constantFrom("max", "pro", ""),
      apiKeySource: fc.constantFrom("none", "ANTHROPIC_API_KEY", "apiKeyHelper"),
    },
    { requiredKeys: [] },
  );
  await fc.assert(
    fc.asyncProperty(account, fc.constantFrom("none", "ANTHROPIC_API_KEY"), async (info, initSource) => {
      const { session, processes } = harness({ account: info });
      const subscribed =
        info.apiProvider === "firstParty" &&
        info.subscriptionType !== undefined &&
        info.subscriptionType !== "" &&
        (info.apiKeySource === undefined || info.apiKeySource === "none");
      const sent = await session.send("hello", [], false).then(
        () => true,
        () => false,
      );
      await settle();
      const [opened] = processes;
      assert.equal(sent, subscribed);
      assert.equal(opened?.received.length ?? 0, subscribed ? 1 : 0);
      assert.equal(opened?.closed() ?? true, !subscribed);
      if (opened !== undefined && subscribed) {
        opened.emit(initMessage("session", initSource));
        await settle();
        assert.equal(opened.closed(), initSource !== "none");
        assert.equal(session.state().failure !== "", initSource !== "none");
      }
      session.close();
    }),
    { numRuns: 100 },
  );
});

await test("Claude Code's guess at the next prompt shows after a turn and clears once the owner sends", async () => {
  const { session, processes } = harness({});
  await session.send("hello", [], false);
  const [opened] = processes;
  assert.ok(opened !== undefined);
  assert.equal(opened.options.promptSuggestions, true);
  opened.emit(initMessage("s-1", "none"));
  opened.emit(resultMessage("s-1"));
  opened.emit(sdkMessage({ type: "prompt_suggestion", suggestion: "run the tests", uuid: crypto.randomUUID(), session_id: "s-1" }));
  await settle();
  assert.equal(session.state().suggestion, "run the tests");
  await session.send("something else", [], false);
  assert.equal(session.state().suggestion, "");
  session.close();
});

const asked = async (program: boolean, permissionMode: string, toolName: string) => {
  const { session, processes } = harness({ binding: { ...freshBinding, permissionMode }, program });
  await session.send("clean up", [], false);
  const canUseTool = processes[0]?.options.canUseTool;
  assert.ok(canUseTool !== undefined);
  const ended = new AbortController();
  const input = { command: "rm -f db/*" };
  const waiting = Symbol("waiting");
  const answer = canUseTool(toolName, input, { signal: ended.signal, toolUseID: "tool", requestId: "request" });
  await settle();
  const outcome = await Promise.race([answer, Promise.resolve(waiting)]);
  const items = session.items().filter((item) => ["permission", "question", "plan"].includes(item.content.case ?? ""));
  ended.abort();
  session.close();
  return { waits: outcome === waiting, outcome, answered: items.map((item) => (item.content.value as { answered?: boolean }).answered) };
};

await test("in a program's tab with permissions bypassed a request is refused at once with a way on; in the owner's, or with permissions asked, it waits", async () => {
  await fc.assert(
    fc.asyncProperty(fc.constantFrom("Bash", "AskUserQuestion", "ExitPlanMode"), async (toolName) => {
      const alone = await asked(true, "bypassPermissions", toolName);
      assert.equal(alone.waits, false);
      assert.deepEqual(alone.answered, [true]);
      assert.ok(typeof alone.outcome === "object" && alone.outcome?.behavior === "deny" && alone.outcome.message.startsWith(toolName === "Bash" ? "This did not run" : "Nobody watches"));
      for (const [program, mode] of [
        [false, "bypassPermissions"],
        [true, "default"],
      ] as const) {
        const watched = await asked(program, mode, toolName);
        assert.equal(watched.waits, true);
        assert.deepEqual(watched.answered, [false]);
      }
    }),
    { numRuns: 6 },
  );
});

const savedMessage = (type: "user" | "assistant", text: string): SessionMessage => ({
  type,
  uuid: randomUUID(),
  session_id: "saved",
  message: type === "user" ? { role: "user", content: text } : { role: "assistant", id: randomUUID(), content: [{ type: "text", text }] },
  parent_tool_use_id: null,
  parent_agent_id: null,
});

const wordsOf = (session: Harness["session"]): readonly unknown[] =>
  session.items().flatMap((item) => (item.content.case === "userText" || item.content.case === "assistantText" ? [item.content.value] : []));

await test("going back leaves the tab at Claude's last words before the message, in a copy that the next message goes on in; the first message leaves it empty", async () => {
  const talk = [savedMessage("user", "one"), savedMessage("assistant", "first"), savedMessage("user", "two"), savedMessage("assistant", "second"), savedMessage("user", "three"), savedMessage("assistant", "third")];
  const files = new Map<string, readonly SessionMessage[]>([["old", talk]]);
  const bindings: BindingPatch[] = [];
  let resets = 0;
  const { session, processes } = harness({
    binding: { ...freshBinding, sessionId: "old" },
    onBinding: (change) => {
      bindings.push(change);
    },
    onReset: () => {
      resets += 1;
    },
    saved: {
      getSessionMessages: (id) => Promise.resolve([...(files.get(id) ?? [])]),
      forkSession: (id, options) => {
        const from = files.get(id) ?? [];
        const kept = from.slice(0, from.findIndex((message) => message.uuid === options?.upToMessageId) + 1);
        files.set(`copy of ${id}`, kept.map((message) => ({ ...message, uuid: randomUUID() })));
        return Promise.resolve({ sessionId: `copy of ${id}` });
      },
    },
  });
  await session.history();
  await assert.rejects(session.rewind(randomUUID()), /compacted/u);

  await session.send("four", [], false);
  await assert.rejects(session.rewind(talk[2]?.uuid ?? ""), /Claude is working/u);
  assert.equal(resets, 0);
  processes[0]?.emit(initMessage("old", "none"));
  processes[0]?.emit(resultMessage("old"));
  await settle();

  await session.rewind(talk[2]?.uuid ?? "");
  assert.deepEqual(wordsOf(session), ["one", "first"]);
  assert.equal(resets, 1);
  assert.equal(processes[0]?.closed(), true);
  assert.equal(bindings.findLast((change) => "sessionId" in change)?.sessionId, "copy of old");
  assert.equal(files.get("old")?.length, 6, "the one it came from is whole");

  await session.send("another way", [], false);
  assert.equal(processes[1]?.options.resume, "copy of old");
  processes[1]?.emit(initMessage("copy of old", "none"));
  processes[1]?.emit(resultMessage("copy of old"));
  await settle();

  await session.rewind(files.get("copy of old")?.[0]?.uuid ?? "");
  assert.deepEqual(wordsOf(session), []);
  assert.equal(session.state().sessionId, "");
  await session.send("anew", [], false);
  assert.equal(processes[2]?.options.resume, undefined);
});
