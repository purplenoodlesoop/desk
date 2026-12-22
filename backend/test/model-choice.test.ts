import assert from "node:assert/strict";
import { test } from "node:test";
import fc from "fast-check";
import type { KnownAgent } from "../src/agent/registry.ts";
import { modelMatches } from "../src/claude/session.ts";
import { inNixStore, updatablesOf, updateDue, updateOne, type UpdateDeps } from "../src/host/agent-updates.ts";
import { claudeDefaultsOf, createModelList, offeredModels, rememberModel } from "../src/host/models.ts";
import { initMessage, sdkMessage, settle } from "./fake-sdk.ts";
import { freshBinding, harness } from "./session-harness.ts";

const errorResult = (sessionId: string) =>
  sdkMessage({
    type: "result",
    subtype: "error_during_execution",
    is_error: true,
    errors: ["boom"],
    duration_ms: 10,
    session_id: sessionId,
    uuid: crypto.randomUUID(),
  });

await test("a tab reopened after an error starts on its own model and effort, not the one the last process fell back to", async () => {
  const { session, processes } = harness({ binding: { ...freshBinding, model: "fable", effort: "max" } });
  await session.send("one", [], false);
  const [first] = processes;
  assert.ok(first !== undefined);
  assert.equal(first.options.model, "fable");
  assert.equal(first.options.effort, "max");
  first.emit(initMessage("s", "none", "claude-opus-5-5"));
  first.emit(errorResult("s"));
  first.end();
  await settle();
  await session.send("two", [], false);
  await settle();
  const second = processes[1];
  assert.ok(second !== undefined);
  assert.equal(second.options.model, "fable");
  assert.equal(second.options.effort, "max");
  session.close();
});

await test("when Claude Code reports another model than the tab's choice, deskd puts the choice back; the alias's own family is no mismatch", async () => {
  const fallen = harness({ binding: { ...freshBinding, model: "fable" } });
  await fallen.session.send("hi", [], false);
  const [process] = fallen.processes;
  assert.ok(process !== undefined);
  process.emit(initMessage("s", "none", "claude-opus-5-5"));
  await settle();
  assert.deepEqual(process.models, ["fable"]);
  fallen.session.close();

  const matching = harness({ binding: { ...freshBinding, model: "fable" } });
  await matching.session.send("hi", [], false);
  const [same] = matching.processes;
  assert.ok(same !== undefined);
  same.emit(initMessage("s", "none", "claude-fable-5-2"));
  await settle();
  assert.deepEqual(same.models, []);
  // The header shows what actually runs.
  assert.equal(matching.session.state().model, "claude-fable-5-2");
  matching.session.close();
});

await test("the model match is exact for ids and by family for aliases", () => {
  fc.assert(
    fc.property(fc.constantFrom("fable", "opus", "sonnet", "haiku"), fc.constantFrom("5", "5-1", "5-2", "5-6"), (family, version) => {
      assert.ok(modelMatches(family, `claude-${family}-${version}`));
      assert.ok(modelMatches(`claude-${family}-${version}`, `claude-${family}-${version}[1m]`));
      assert.ok(!modelMatches(family === "opus" ? "sonnet" : "opus", `claude-${family}-${version}`));
    }),
  );
  assert.ok(modelMatches("default", "claude-opus-5-6"));
});

await test("Opus 5.6 at high effort is the default only for a tab without its own choice", async () => {
  const bare = harness({});
  await bare.session.send("hi", [], false);
  assert.equal(bare.processes[0]?.options.model, "claude-opus-5-6");
  assert.equal(bare.processes[0]?.options.effort, "high");
  bare.session.close();
  const own = harness({ binding: { ...freshBinding, model: "sonnet", effort: "low" } });
  await own.session.send("hi", [], false);
  assert.equal(own.processes[0]?.options.model, "sonnet");
  assert.equal(own.processes[0]?.options.effort, "low");
  own.session.close();
  assert.deepEqual(claudeDefaultsOf({}), { model: "claude-opus-5-6", effort: "high" });
  assert.deepEqual(claudeDefaultsOf({ DESK_CLAUDE_MODEL: "", DESK_CLAUDE_EFFORT: "max" }), { model: undefined, effort: "max" });
});

await test("a tab is offered Claude Code's models, then the default and ids typed before that it does not list, once each", () => {
  const listed = [{ value: "opus", displayName: "Opus 5.5", description: "" }];
  const offered = offeredModels(listed, ["claude-opus-5-6", "claude-x", "opus"], "claude-opus-5-6");
  assert.deepEqual(
    offered.map((model) => model.value),
    ["opus", "claude-opus-5-6", "claude-x"],
  );
  assert.deepEqual(rememberModel(["a", "b"], "b"), ["b", "a"]);
  assert.equal(rememberModel(Array.from({ length: 30 }, (_, i) => `m${String(i)}`), "new").length, 20);
});

await test("asking a closed tab for its models starts no Claude Code; an open one answers from its own", async () => {
  const { session, processes } = harness({ binding: { ...freshBinding, sessionId: "finished" } });
  assert.equal(session.models(), undefined);
  await settle();
  assert.equal(processes.length, 0);
  await session.send("hi", [], false);
  assert.deepEqual(await session.models(), []);
  assert.equal(processes.length, 1);
  session.close();
});

const model = (value: string) => ({ value, displayName: value, description: "" });

await test("every tab asking at once shares one probe, a running session's list replaces it, and a failed one is asked again", async () => {
  const answers = [undefined, [model("opus")], [model("never")]];
  const state = { probes: 0 };
  const list = createModelList(() => {
    state.probes += 1;
    return Promise.resolve(answers[state.probes - 1]);
  });
  assert.deepEqual(await list(undefined), []);
  await settle();
  assert.deepEqual(await Promise.all(Array.from({ length: 29 }, () => list(undefined))), Array.from({ length: 29 }, () => [model("opus")]));
  assert.equal(state.probes, 2);
  assert.deepEqual(await list(Promise.resolve([model("fable")])), [model("fable")]);
  assert.deepEqual(await list(undefined), [model("fable")]);
  assert.equal(state.probes, 2);
});

const agent = (id: string, extra: Partial<KnownAgent>): KnownAgent => ({ id, name: id, command: id, args: [], signIn: "", path: `/bin/${id}`, ...extra });

await test("the daily update runs once a day, the first time at start, and only when deskd may be busy with nothing of the owner's", () => {
  const day = 24 * 60 * 60 * 1000;
  fc.assert(
    fc.property(fc.option(fc.integer({ min: 0, max: 10 * day }), { nil: undefined }), fc.integer({ min: 0, max: 10 * day }), fc.boolean(), (lastAgo, at, ready) => {
      const now = new Date(20 * day + at);
      const last = lastAgo === undefined ? undefined : new Date(now.getTime() - lastAgo);
      assert.equal(updateDue(last, now, ready), ready && (lastAgo === undefined || lastAgo >= day));
    }),
  );
});

await test("Claude Code and every agent that says how it updates are kept current; one without an update or not found is left out", () => {
  const targets = updatablesOf("/usr/local/bin/claude", [
    agent("kiro", { update: ["update"] }),
    agent("opencode", {}),
    agent("gone", { update: ["update"], path: undefined }),
  ]);
  assert.deepEqual(
    targets.map((target) => [target.name, target.update]),
    [
      ["Claude Code", ["update"]],
      ["kiro", ["update"]],
    ],
  );
  assert.deepEqual(updatablesOf(undefined, []), []);
});

await test("an agent in the Nix store or not writable is skipped; one that updates logs its versions before and after", async () => {
  const lines: string[] = [];
  const calls: string[][] = [];
  let version = "1.0";
  const deps = (real: string, writable: boolean): UpdateDeps => ({
    ready: () => true,
    updatables: () => Promise.resolve([]),
    run: (file, args) => {
      calls.push([file, ...args]);
      if (args[0] === "update") {
        version = "2.0";
      }
      return Promise.resolve({ ok: true, out: `${version} (Tool)\n` });
    },
    realpath: () => Promise.resolve(real),
    writable: () => Promise.resolve(writable),
    log: (line) => {
      lines.push(line);
    },
    now: () => new Date(0),
  });
  assert.ok(inNixStore("/nix/store/abc-claude/bin/claude"));
  await updateOne(deps("/nix/store/abc-claude/bin/claude", true), { name: "Claude Code", path: "/x/claude", update: ["update"] });
  await updateOne(deps("/opt/claude", false), { name: "Claude Code", path: "/x/claude", update: ["update"] });
  assert.deepEqual(calls, []);
  assert.equal(lines.filter((line) => line.includes("skipped")).length, 2);
  await updateOne(deps("/home/me/.local/share/claude/2.1", true), { name: "Claude Code", path: "/x/claude", update: ["update"] });
  assert.equal(lines.at(-1)?.includes("1.0 (Tool) → 2.0 (Tool)"), true);
});
