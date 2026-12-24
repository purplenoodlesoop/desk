import assert from "node:assert/strict";
import { fileURLToPath } from "node:url";
import { test } from "node:test";
import { setTimeout as delay } from "node:timers/promises";
import fc from "fast-check";
import type { Action, Judge } from "../src/agent/judge.ts";
import { argsFor, signInAt, type AgentSpec } from "../src/agent/registry.ts";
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
  /** What deskd was given to keep, in its places. */
  readonly kept: Item[];
};

type Opening = {
  readonly env?: Readonly<Record<string, string>>;
  readonly flags?: Pick<AgentSpec, "modelFlag" | "effortFlag" | "trustArgs" | "liveArgs" | "model" | "effort">;
  readonly model?: string;
  readonly effort?: string;
  readonly permissionMode?: string;
  readonly instructions?: string;
  readonly sessionId?: string;
  readonly judge?: Judge;
  readonly kept?: readonly Item[];
};

const open = (scenario: string, opening: Opening = {}): Run => {
  const env = opening.env ?? {};
  const items = new Map<string, Item>();
  const deltas = new Map<string, string>();
  const states: ClaudeTabState[] = [];
  const kept: Item[] = [];
  const session = createAgentSession(
    {
      known: () => Promise.resolve(),
      agent: () => ({
        id: "fake",
        name: "Fake",
        command: "fake",
        args: [fakeAgent, scenario],
        signIn: "fake login",
        path: process.execPath,
        ...opening.flags,
      }),
      env: { ...agentEnvironment(env, []), PATH: process.env["PATH"] ?? "" },
      images,
      log: () => undefined,
      now: () => new Date(),
      processes: () => Promise.resolve([]),
      kill: () => undefined,
      judge: () => opening.judge,
    },
    {
      tabId: "tab",
      cwd: process.cwd(),
      binding: {
        kind: "agent",
        agentId: "fake",
        sessionId: opening.sessionId,
        model: opening.model,
        effort: opening.effort,
        permissionMode: opening.permissionMode,
        running: false,
      },
      instructions: opening.instructions,
      queue: [],
      draft: { text: "", images: [] },
      kept: () => opening.kept ?? [],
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
      keep: (changed) => {
        for (const { position, item } of changed) {
          kept[position] = item;
        }
      },
      queue: () => undefined,
      draft: () => undefined,
      waiting: () => undefined,
      turnFinished: () => undefined,
      name: () => undefined,
    },
  );
  return { session, items, deltas, states, kept };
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
      const run = open("env", { env });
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

await test("an agent's command line carries the tab's model, effort and trust exactly where the agent takes them", () => {
  const spec = fc.record(
    { modelFlag: fc.constantFrom("--model", "-m"), effortFlag: fc.constant("--effort"), trustArgs: fc.constant(["--trust-all-tools"]) },
    { requiredKeys: [] },
  );
  const wanted = fc.record({
    model: fc.option(fc.constantFrom("claude-opus-5.5", "auto"), { nil: undefined }),
    effort: fc.option(fc.constantFrom("high", "max"), { nil: undefined }),
    permissionMode: fc.option(fc.constantFrom("bypassPermissions", "default"), { nil: undefined }),
  });
  fc.assert(
    fc.property(spec, wanted, (flags, tab) => {
      const args = argsFor({ id: "a", name: "A", command: "a", args: ["acp"], signIn: "", ...flags }, tab);
      assert.deepEqual(args, [
        "acp",
        ...(flags.modelFlag !== undefined && tab.model !== undefined ? [flags.modelFlag, tab.model] : []),
        ...(flags.effortFlag !== undefined && tab.effort !== undefined ? [flags.effortFlag, tab.effort] : []),
        ...(flags.trustArgs !== undefined && tab.permissionMode === "bypassPermissions" ? flags.trustArgs : []),
      ]);
    }),
  );
});

await test("an agent tab opened with a model, effort and trust starts its agent with them", async () => {
  const run = open("args", {
    flags: { modelFlag: "--model", effortFlag: "--effort", trustArgs: ["--trust-all-tools"] },
    model: "claude-opus-5.5",
    effort: "high",
    permissionMode: "bypassPermissions",
  });
  try {
    await run.session.send("which flags?", [], false);
    await until("the turn to end", () => idle(run));
    assert.deepEqual(JSON.parse(assistantText(run)), ["--model", "claude-opus-5.5", "--effort", "high", "--trust-all-tools"]);
    assert.equal(run.session.state().effort, "high");
  } finally {
    run.session.close();
  }
});

await test("in a tab whose tools run unasked, an agent's permission request is allowed at once, never left waiting", async () => {
  const run = open("permission", { permissionMode: "bypassPermissions" });
  try {
    await run.session.send("clean up", [], false);
    await until("the turn to end", () => idle(run));
    assert.equal(assistantText(run), "chose yes");
    assert.equal(
      run.session.items().some((item) => item.content.case === "permission"),
      false,
    );
  } finally {
    run.session.close();
  }
});

const judgeSaying = (allowed: boolean, seen: Action[] = []): Judge => ({
  name: "Haiku",
  decide: (action) => {
    seen.push(action);
    return Promise.resolve({ allowed, reason: "it said so" });
  },
  close: () => undefined,
});

const permissions = (run: Run): readonly { readonly answered: boolean; readonly allowed: boolean; readonly summary: string; readonly toolName: string }[] =>
  run.session.items().flatMap((item) => (item.content.case === "permission" ? [item.content.value] : []));

await test("on auto the judge reads what the agent wants to do, and what it allows runs with a line that says why", async () => {
  const seen: Action[] = [];
  const run = open("permission", { judge: judgeSaying(true, seen) });
  try {
    assert.equal(run.session.state().permissionMode, "default");
    await run.session.setPermissionMode("auto");
    await run.session.send("clean up", [], false);
    await until("the turn to end", () => idle(run) && assistantText(run) !== "");
    assert.equal(assistantText(run), "chose yes");
    assert.deepEqual(permissions(run).map((each) => [each.answered, each.toolName, each.summary]), [[true, "Haiku: it said so", "rm -rf build"]]);
    assert.deepEqual(seen.map((action) => [action.folder, action.wanted]), [[process.cwd(), ["clean up"]]]);
  } finally {
    run.session.close();
  }
});

await test("what the judge does not allow is refused with its reason, and nobody is waited for", async () => {
  const seen: Action[] = [];
  const run = open("permission", { judge: judgeSaying(false, seen) });
  try {
    await run.session.setPermissionMode("auto");
    await run.session.send("clean up", [], false);
    await until("the refused turn to end", () => idle(run) && assistantText(run) !== "");
    assert.match(assistantText(run), /^chose no \{"kiro":\{"rejectionReason":"It was not the user who refused this but Haiku, the automatic safety check: it said so\. /u);
    assert.deepEqual(permissions(run).map((each) => [each.answered, each.allowed, each.toolName]), [[true, false, "Haiku: it said so"]]);
    await run.session.send("yes, do it", [], false);
    await until("the question after the owner's answer", () => seen.length === 2 && run.session.state().turn === TurnState.WAITING_FOR_YOU);
    assert.deepEqual(seen.map((action) => action.refused?.length), [0, 1]);
    assert.match(seen[1]?.refused?.[0] ?? "", /rm -rf build/u);
    await assert.rejects(run.session.setPermissionMode("plan"), /ask, or run on auto/u);
  } finally {
    run.session.close();
  }
});

await test("the third refusal in a row comes to the owner", async () => {
  const seen: Action[] = [];
  const run = open("thrice", { judge: judgeSaying(false, seen) });
  try {
    await run.session.setPermissionMode("auto");
    await run.session.send("clean up", [], false);
    await until("the third question", () => run.session.state().turn === TurnState.WAITING_FOR_YOU);
    assert.equal(seen.length, 3);
    assert.equal(permissions(run).at(-1)?.summary, "rm -rf build\n\nHaiku: it said so");
  } finally {
    run.session.close();
  }
});

await test("in a tab that asks nothing is judged", async () => {
  const seen: Action[] = [];
  const run = open("permission", { judge: judgeSaying(true, seen) });
  try {
    await run.session.send("clean up", [], false);
    await until("the question", () => run.session.state().turn === TurnState.WAITING_FOR_YOU);
    assert.equal(seen.length, 0);
  } finally {
    run.session.close();
  }
});

await test("on auto an ordinary file of the project is read unasked, and the judge is told of one that may hold secrets", async () => {
  const seen: Action[] = [];
  const run = open("file", { judge: judgeSaying(true, seen) });
  try {
    await run.session.setPermissionMode("auto");
    await run.session.send("lib/notes.txt", [], false);
    await until("the file to be read", () => idle(run) && assistantText(run) === "chose yes");
    assert.equal(permissions(run).length, 0);
    await run.session.send("app/.env", [], false);
    await until("the judged file", () => idle(run) && seen.length === 1);
    assert.equal(permissions(run).at(-1)?.summary, "Read File: app/.env");
    assert.equal(seen[0]?.namesSecret, true);
  } finally {
    run.session.close();
  }
});

await test("the judge reads the owner's last three messages, the newest last", async () => {
  const seen: Action[] = [];
  const run = open("permission", { judge: judgeSaying(true, seen) });
  try {
    await run.session.setPermissionMode("auto");
    for (const [at, text] of ["one", "two", "three", "four"].entries()) {
      await run.session.send(text, [], false);
      await until(`answer ${at}`, () => idle(run) && seen.length === at + 1);
    }
    assert.deepEqual(seen.at(-1)?.wanted, ["two", "three", "four"]);
  } finally {
    run.session.close();
  }
});

await test("the folder of a command just allowed is not judged again, another's is", async () => {
  const seen: Action[] = [];
  const run = open("folder", { judge: judgeSaying(true, seen) });
  try {
    await run.session.setPermissionMode("auto");
    await run.session.send("what time is it", [], false);
    await until("the turn to end", () => idle(run) && assistantText(run) === "chose yeschose yeschose yes");
    assert.deepEqual(permissions(run).map((each) => each.summary), ["date", "List Directory: ."]);
    assert.equal(seen.length, 2);
  } finally {
    run.session.close();
  }
});

await test("what a guard asks is the owner's to answer on auto too, and is refused where nobody is there", async () => {
  const auto = open("guard", { judge: judgeSaying(true) });
  const unasked = open("guard", { permissionMode: "bypassPermissions" });
  try {
    await auto.session.setPermissionMode("auto");
    await auto.session.send("clean up", [], false);
    await until("the guard's question", () => auto.session.state().turn === TurnState.WAITING_FOR_YOU);
    await unasked.session.send("clean up", [], false);
    await until("the refused turn to end", () => idle(unasked) && assistantText(unasked) !== "");
    assert.equal(assistantText(unasked), "chose no");
  } finally {
    auto.session.close();
    unasked.session.close();
  }
});

await test("the tab of an agent without a judge always asks", async () => {
  const run = open("permission");
  await assert.rejects(run.session.setPermissionMode("auto"), /no permission modes/u);
  assert.equal(run.session.state().permissionMode, "");
});

await test("a tab's instructions lead the first prompt of its session, and only that one", async () => {
  const run = open("prompt", { instructions: "Work the ticket." });
  try {
    await run.session.send("Ticket 7.", [], false);
    await until("the first turn to end", () => idle(run));
    const first: unknown = JSON.parse(assistantText(run));
    assert.ok(Array.isArray(first) && first.length === 2);
    assert.match(String(first[0]), /Work the ticket\./u);
    assert.equal(first[1], "Ticket 7.");
    await run.session.send("Go on.", [], false);
    await until("the second reply", () => idle(run) && assistantText(run).includes("Go on."));
    assert.ok(assistantText(run).endsWith(JSON.stringify(["Go on."])));
  } finally {
    run.session.close();
  }
});

const kiro = { modelFlag: "--model", effortFlag: "--effort", effort: "high" };

const liveKiro = { ...kiro, liveArgs: ["--live"], model: "big" };

const asked = async (run: Run, text: string): Promise<void> => {
  const before = assistantText(run);
  await run.session.send(text, [], false);
  await until(`the answer to ${text}`, () => idle(run) && assistantText(run) !== before);
};

await test("a tab given no effort starts its agent at the agent's usual one, and shows what the agent says it runs at", async () => {
  const run = open("kiro", { flags: kiro });
  try {
    assert.equal(run.session.state().effort, "high");
    await asked(run, "one");
    assert.equal(assistantText(run), `["--effort","high"];`);
    assert.equal(run.session.state().effort, "high");
    const offered = (await run.session.models()) ?? [];
    assert.deepEqual(offered.map((model) => model.supportedEffortLevels), [["low", "high", "max"], ["low", "high", "max"]]);
  } finally {
    run.session.close();
  }
});

await test("another effort or model starts the agent again on the same conversation", async () => {
  const run = open("kiro", { flags: kiro });
  try {
    await asked(run, "one");
    await run.session.setEffort("max");
    assert.equal(run.session.state().effort, "max");
    await run.session.setModel("auto");
    assert.equal(run.session.state().model, "auto");
    await asked(run, "two");
    assert.equal(assistantText(run), `["--effort","high"];["--model","auto","--effort","max"];`);
    assert.equal(run.session.state().sessionId, "fake-session");
    assert.equal(run.session.items().some((item) => item.content.case === "notice" || item.content.case === "interrupted"), false);
    await assert.rejects(run.session.setEffort("medium"), /does not take the effort medium/u);
  } finally {
    run.session.close();
  }
});

await test("an effort chosen during a turn waits for its end, and the queued message runs at it", async () => {
  const run = open("kiro", { flags: kiro });
  try {
    await run.session.send("one", [], false);
    await run.session.send("two", [], false);
    const told = async (): Promise<boolean> => ((await run.session.models()) ?? []).some((model) => model.supportedEffortLevels?.includes("low") === true);
    while (!(await told())) {
      await delay(5);
    }
    await run.session.setEffort("low");
    assert.equal(run.session.state().effort, "low");
    await until("both answers", () => idle(run) && assistantText(run).split(";").length === 3);
    assert.equal(assistantText(run), `["--effort","high"];["--effort","low"];`);
  } finally {
    run.session.close();
  }
});

await test("the owner's tab of an agent that switches while it runs starts without flags, on the agent's usual model and effort", async () => {
  const run = open("live", { flags: liveKiro });
  try {
    assert.equal(run.session.state().effort, "high");
    await asked(run, "one");
    assert.equal(assistantText(run), "--live big high;");
    assert.equal(run.session.state().model, "big");
    assert.equal(run.session.state().effort, "high");
    const offered = (await run.session.models()) ?? [];
    assert.deepEqual(offered.map((model) => [model.value, model.supportedEffortLevels]), [
      ["auto", []],
      ["big", ["low", "medium", "high"]],
      ["small", ["low", "medium", "high"]],
    ]);
  } finally {
    run.session.close();
  }
});

await test("a new tab waits for the models that its agent lists a moment after it opened", async () => {
  const run = open("late-live", { flags: liveKiro });
  try {
    await asked(run, "one");
    assert.equal(assistantText(run), "--live big high;");
  } finally {
    run.session.close();
  }
});

await test("it switches while it runs, and the effort holds through another model and one that takes none", async () => {
  const run = open("live", { flags: liveKiro });
  try {
    await run.session.setEffort("low");
    await run.session.setModel("small");
    await asked(run, "one");
    await run.session.setModel("auto");
    assert.equal(run.session.state().effort, "");
    await assert.rejects(run.session.setEffort("high"), /no effort setting for this model/u);
    await run.session.setModel("big");
    await asked(run, "two");
    assert.equal(assistantText(run), "--live small low;--live big low;");
    await assert.rejects(run.session.setEffort("huge"), /does not take the effort huge/u);
  } finally {
    run.session.close();
  }
});

await test("a reloaded tab without a choice of its own keeps the model its session has", async () => {
  const run = open("live", { flags: liveKiro, sessionId: "fake-session" });
  try {
    await asked(run, "one");
    assert.equal(run.session.state().model, "auto");
  } finally {
    run.session.close();
  }
});

await test("a program's tab of such an agent is started with the flags", async () => {
  const run = open("args", { flags: { ...liveKiro, trustArgs: ["--trust"] }, model: "small", effort: "low", permissionMode: "bypassPermissions" });
  try {
    await asked(run, "one");
    assert.deepEqual(JSON.parse(assistantText(run)), ["--model", "small", "--effort", "low", "--trust"]);
  } finally {
    run.session.close();
  }
});

await test("a session whose process was stopped at rest goes on with the next message", async () => {
  const run = open("kiro", { flags: kiro });
  try {
    await asked(run, "one");
    run.session.close();
    assert.equal(run.session.isOpen(), false);
    await asked(run, "two");
    assert.equal(run.session.state().sessionId, "fake-session");
    assert.deepEqual(run.session.items().flatMap((item) => (item.content.case === "userText" ? [item.content.value] : [])), ["one", "two"]);
    assert.equal(run.session.items().some((item) => item.content.case === "notice" || item.content.case === "interrupted"), false);
  } finally {
    run.session.close();
  }
});

await test("a session that cannot be reloaded gives way to a new one, whose agent still has its flags", async () => {
  const run = open("lost", { flags: kiro, sessionId: "gone" });
  try {
    await asked(run, "one");
    assert.deepEqual(JSON.parse(assistantText(run)), ["--effort", "high"]);
    assert.equal(run.session.items().filter((item) => item.content.case === "notice").length, 1);
    assert.equal(run.session.state().sessionId, "fake-session");
  } finally {
    run.session.close();
  }
});

await test("an agent that reports its model the older way shows that model", async () => {
  const run = open("legacy", { model: "claude-opus-5.5" });
  try {
    await run.session.send("hello", [], false);
    await until("the turn to end", () => idle(run));
    assert.equal(run.session.state().model, "claude-opus-5.5");
  } finally {
    run.session.close();
  }
});

await test("a kept conversation is read without starting the agent, and a whole one is what deskd is given to keep", async () => {
  const first = open("turn");
  await first.session.send("what is in src?", [], false);
  await until("the turn to end", () => idle(first));
  first.session.close();
  const said = first.session.items();
  assert.deepEqual(first.kept, said);

  /* As after a restart: the same tab, its agent not running. */
  const again = open("turn", { sessionId: "earlier", kept: first.kept });
  await again.session.history();
  assert.deepEqual(again.session.items(), said);
  assert.equal(again.session.isOpen(), false);
  assert.equal(again.states.length, 0, "nothing started");

  /* The next message starts it, and the conversation goes on, not doubled. */
  await again.session.send("and now?", [], false);
  await until("the second turn to end", () => again.session.isOpen() && idle(again));
  assert.deepEqual(again.session.items().slice(0, said.length), said);
  assert.equal(again.session.items().filter((item) => item.content.case === "userText").length, 2);
  again.session.close();
});
