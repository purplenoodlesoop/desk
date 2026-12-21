import assert from "node:assert/strict";
import { fileURLToPath } from "node:url";
import { test } from "node:test";
import fc from "fast-check";
import { signInAt } from "../src/agent/registry.ts";
import { createAgentSession } from "../src/agent/session.ts";
import type { Session } from "../src/claude/session.ts";
import { agentEnvironment, scrubbed } from "../src/gate/environment.ts";
import { TurnState, type ClaudeTabState, type Item } from "../src/gen/desk/v1/claude_pb.js";
import type { Images } from "../src/host/images.ts";

const fakeAgent = fileURLToPath(new URL("fake-agent.ts", import.meta.url));

const images: Images = {
  put: (mediaType) => ({ mediaType, file: crypto.randomUUID() }),
  kept: () => false,
  bytes: () => new Uint8Array(),
  read: () => Promise.resolve(undefined),
  keepOnly: () => undefined,
};

type Run = {
  readonly session: Session;
  readonly items: Map<string, Item>;
  readonly deltas: Map<string, string>;
  readonly states: ClaudeTabState[];
};

const open = (scenario: string, env: Readonly<Record<string, string>> = {}): Run => {
  const items = new Map<string, Item>();
  const deltas = new Map<string, string>();
  const states: ClaudeTabState[] = [];
  const session = createAgentSession(
    {
      agent: () => ({ id: "fake", name: "Fake", command: "fake", args: [fakeAgent, scenario], signIn: "fake login", path: process.execPath }),
      env: { ...agentEnvironment(env, []), PATH: process.env["PATH"] ?? "" },
      images,
      log: () => undefined,
      now: () => new Date(),
      processes: () => Promise.resolve([]),
      kill: () => undefined,
    },
    {
      tabId: "tab",
      cwd: process.cwd(),
      binding: { kind: "agent", agentId: "fake", sessionId: undefined, model: undefined, running: false },
      queue: [],
      draft: { text: "", images: [] },
    },
    {
      state: (state) => {
        states.push(state);
      },
      item: (item) => {
        items.set(item.id, item);
      },
      delta: (itemId, text) => {
        deltas.set(itemId, (deltas.get(itemId) ?? "") + text);
      },
      historyReset: () => undefined,
      binding: () => undefined,
      queue: () => undefined,
      draft: () => undefined,
      waiting: () => undefined,
      turnFinished: () => undefined,
      name: () => undefined,
    },
  );
  return { session, items, deltas, states };
};

const until = async (what: string, ready: () => boolean): Promise<void> => {
  const deadline = Date.now() + 10_000;
  while (!ready()) {
    if (Date.now() > deadline) {
      throw new Error(`timed out waiting for ${what}`);
    }
    await new Promise<void>((resolve) => {
      setTimeout(resolve, 10);
    });
  }
};

const idle = (run: Run): boolean => run.session.state().turn === TurnState.IDLE;

const contents = (run: Run): readonly Item["content"][] => run.session.items().map((item) => item.content);

const assistantText = (run: Run): string =>
  run.session
    .items()
    .flatMap((item) => (item.content.case === "assistantText" ? [item.content.value] : []))
    .join("");

await test("a turn folds a thought, a tool call and its update, a plan and a streamed answer into the transcript", async () => {
  const run = open("turn");
  try {
    await run.session.send("what is in src?", [], false);
    await until("the turn to end", () => idle(run));
    const kinds = contents(run).map((content) => content.case);
    assert.deepEqual(kinds, ["userText", "thinking", "toolCall", "assistantText"]);
    const call = contents(run).find((content) => content.case === "toolCall")?.value;
    assert.ok(typeof call === "object" && "toolUseId" in call);
    assert.equal(call.done, true);
    assert.equal(call.result, "main.ts");
    assert.equal(assistantText(run), "There is one file.");
    const answer = run.session.items().find((item) => item.content.case === "assistantText");
    assert.ok(answer !== undefined);
    assert.equal(`${run.items.get(answer.id)?.content.value as string}${run.deltas.get(answer.id) ?? ""}`, "There is one file.");
    assert.deepEqual(
      run.session.state().tasks.map((task) => task.content),
      ["Read main.ts", "Answer"],
    );
    assert.equal(run.session.state().model, "abliteration/abliterated-model");
    assert.equal(run.session.state().provider, "abliteration");
  } finally {
    run.session.close();
  }
});

await test("a permission request waits in the tab and the owner's allow or deny reaches the agent as its option", async () => {
  await fc.assert(
    fc.asyncProperty(fc.boolean(), async (allow) => {
      const run = open("permission");
      try {
        await run.session.send("clean up", [], false);
        await until("the permission request", () => run.session.state().turn === TurnState.WAITING_FOR_YOU);
        const request = run.session.items().find((item) => item.content.case === "permission");
        assert.ok(request?.content.case === "permission");
        run.session.answer(request.content.value.requestId, allow ? { kind: "allow" } : { kind: "deny", message: "" });
        await until("the turn to end", () => idle(run));
        assert.equal(assistantText(run), allow ? "chose yes" : "chose no");
        const answered = run.session.items().find((item) => item.id === request.id);
        assert.ok(answered?.content.case === "permission");
        assert.equal(answered.content.value.answered, true);
        assert.equal(answered.content.value.allowed, allow);
      } finally {
        run.session.close();
      }
    }),
    { numRuns: 4 },
  );
});

await test("Esc cancels the running turn: the agent gets session/cancel and the turn ends", async () => {
  const run = open("cancel");
  try {
    await run.session.send("go", [], false);
    await until("the agent to start writing", () => assistantText(run) === "working");
    await run.session.interrupt();
    await until("the turn to end", () => idle(run));
    assert.ok(contents(run).some((content) => content.case === "interrupted"));
  } finally {
    run.session.close();
  }
});

await test("an agent set to an Anthropic model is refused before anything is sent", async () => {
  const run = open("anthropic");
  try {
    await assert.rejects(run.session.send("hello", [], false));
    const state = run.session.state();
    assert.equal(state.turn, TurnState.FAILED);
    assert.match(state.failure, /billed by Anthropic per use/u);
    assert.equal(
      run.session.items().filter((item) => item.content.case === "userText").length,
      0,
    );
  } finally {
    run.session.close();
  }
});

await test("an agent that needs authentication offers its own sign-in command", async () => {
  const run = open("auth");
  try {
    await assert.rejects(run.session.send("hello", [], false));
    assert.equal(run.session.state().signIn, "fake login");
  } finally {
    run.session.close();
  }
});

await test("agent processes never see an Anthropic or Claude credential or endpoint", async () => {
  const names = fc.oneof(
    fc.constantFrom(...scrubbed),
    fc.stringMatching(/^ANTHROPIC_[A-Z_]{1,12}$/u),
    fc.stringMatching(/^CLAUDE_CODE_[A-Z_]{1,12}$/u),
    fc.stringMatching(/^[A-Z][A-Z_]{0,12}$/u),
  );
  process.env["ANTHROPIC_API_KEY"] = "inherited";
  await fc.assert(
    fc.asyncProperty(fc.dictionary(names, fc.stringMatching(/^[a-z0-9]{0,8}$/u), { minKeys: 1 }), async (env) => {
      const run = open("env", env);
      try {
        await run.session.send("env?", [], false);
        await until("the turn to end", () => idle(run));
        const seen: unknown = JSON.parse(assistantText(run));
        assert.ok(Array.isArray(seen));
        assert.deepEqual(
          seen.filter((name) => typeof name === "string" && (scrubbed.some((each) => each === name) || name.startsWith("ANTHROPIC_") || name.startsWith("CLAUDE_CODE_"))),
          [],
        );
      } finally {
        run.session.close();
      }
    }),
    { numRuns: 5 },
  );
});

await test("an agent's sign-in runs the agent where deskd found it, so a shell tab without it on PATH still signs in", () => {
  const path = "/nix/store/x-opencode/bin/opencode";
  assert.equal(signInAt("opencode auth login", "opencode", path), `${path} auth login`);
  assert.equal(signInAt("opencode", "opencode", path), path);
  assert.equal(signInAt("opencode auth login", "opencode", undefined), "opencode auth login");
  assert.equal(signInAt("opencodex login", "opencode", path), "opencodex login");
});

await test("a Claude model another provider serves is the agent's own business; only Anthropic's per-use billing is refused", async () => {
  const { isAnthropic } = await import("../src/agent/provider.ts");
  assert.equal(isAnthropic({ value: "anthropic/claude-sonnet-4", name: "Claude Sonnet 4" }), true);
  assert.equal(isAnthropic({ value: "claude-sonnet-4.5", name: "Claude Sonnet 4.5" }), false);
  assert.equal(isAnthropic({ value: "kiro/claude-opus", name: "Kiro / Claude Opus" }), false);
  assert.equal(isAnthropic({ value: "x", name: "Anthropic / Claude Haiku" }), true);
});
