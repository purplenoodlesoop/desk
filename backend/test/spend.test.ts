import assert from "node:assert/strict";
import { test } from "node:test";
import fc from "fast-check";
import { everyTab, keepTabs, recordTurn, shareOf, type Spends } from "../src/status/spend.ts";
import { mayUpdate, toResume, updateStep } from "../src/host/update.ts";
import type { Binding, Tab } from "../src/layout/workspace.ts";
import { initMessage, sdkMessage, settle } from "./fake-sdk.ts";
import { harness } from "./session-harness.ts";

await test("a tab's spend is what each turn added to its session's cost, from nothing every week, and desk's total is every tab's", () => {
  const turns = fc.array(
    fc.record({ tab: fc.constantFrom("a", "b"), added: fc.double({ min: 0, max: 50, noNaN: true }), newWeek: fc.boolean() }),
    { maxLength: 40 },
  );
  fc.assert(
    fc.property(turns, (list) => {
      const totals = new Map<string, number>();
      let spends: Spends = new Map();
      const expected = new Map<string, number>();
      let weeks = 0;
      let week = "w0";
      for (const turn of list) {
        if (turn.newWeek) {
          weeks += 1;
          week = `w${String(weeks)}`;
          expected.clear();
        }
        const total = (totals.get(turn.tab) ?? 0) + turn.added;
        totals.set(turn.tab, total);
        spends = recordTurn(spends, turn.tab, total, false, week);
        expected.set(turn.tab, (expected.get(turn.tab) ?? 0) + turn.added);
      }
      for (const tab of ["a", "b"]) {
        const spend = spends.get(tab);
        const spent = spend?.week === week ? spend.spent : 0;
        assert.ok(Math.abs(spent - (expected.get(tab) ?? 0)) < 1e-6);
      }
      const desk = spends.get(everyTab);
      const sum = [...expected.values()].reduce((a, b) => a + b, 0);
      assert.ok(Math.abs((desk?.week === week ? desk.spent : 0) - sum) < 1e-6);
    }),
  );
});

await test("a resumed session's earlier cost is not this week's; a new conversation's total counts whole", () => {
  const resumed = recordTurn(new Map(), "a", 40, true, "w");
  assert.equal(resumed.get("a")?.spent, 0);
  const next = recordTurn(resumed, "a", 43, true, "w");
  assert.equal(next.get("a")?.spent, 3);
  const cleared = recordTurn(next, "a", 2, true, "w");
  assert.equal(cleared.get("a")?.spent, 5);
  assert.equal(recordTurn(new Map(), "b", 7, false, "w").get("b")?.spent, 7);
});

await test("each tab's share of the limit is its part of desk's spend this week; closing a tab keeps desk's total", () => {
  let spends: Spends = recordTurn(new Map(), "a", 3, false, "w");
  spends = recordTurn(spends, "b", 1, false, "w");
  assert.equal(shareOf(spends, "a", "w", 0.2), 0.15000000000000002);
  assert.equal(shareOf(spends, "a", "next", 0.2), 0);
  assert.equal(shareOf(spends, "a", undefined, 0.2), 0);
  const kept = keepTabs(spends, new Set(["a"]));
  assert.equal(kept.has("b"), false);
  assert.equal(shareOf(kept, "a", "w", 0.2), shareOf(spends, "a", "w", 0.2));
});

await test("a newer deskd takes over only when installed and ready", () => {
  assert.equal(updateStep("/x", undefined, true), "none");
  assert.equal(updateStep("/x", "/x", true), "none");
  assert.equal(updateStep("/x", "/y", false), "wait");
  assert.equal(updateStep("/x", "/y", true), "restart");
});

await test("deskd may update exactly when no tab waits on the owner and nothing runs, but what a finished session left", () => {
  const tab = fc.record({ finished: fc.boolean(), working: fc.boolean(), commands: fc.boolean(), waiting: fc.boolean() });
  fc.assert(
    fc.property(fc.array(tab, { maxLength: 8 }), (tabs) => {
      const cuts = tabs.some((each) => each.working || (each.commands && !each.finished));
      const waits = tabs.some((each) => each.waiting);
      assert.equal(mayUpdate(tabs), !waits && !cuts);
    }),
  );
  const loops = { finished: false, working: true, commands: false, waiting: false };
  assert.equal(mayUpdate([loops]), false);
  assert.equal(mayUpdate([{ ...loops, working: false }]), true);
});

const claudeBinding = (running: boolean): Binding => ({ kind: "claude", sessionId: "s", model: undefined, effort: undefined, permissionMode: undefined, running });
const agentBinding = (running: boolean): Binding => ({ kind: "agent", agentId: "kiro", sessionId: "s", model: undefined, effort: undefined, permissionMode: undefined, running });
const shellBinding: Binding = { kind: "shell", command: undefined };

await test("after a stop, exactly the sessions whose turn was running are told to carry on, the owner's and programs' alike, never a shell or a finished ticket's hidden session", () => {
  const tabArb = fc.record({
    id: fc.uuid(),
    source: fc.constantFrom("", "loop", "eved"),
    hidden: fc.boolean(),
    binding: fc.oneof(fc.boolean().map(claudeBinding), fc.boolean().map(agentBinding), fc.constant(shellBinding)),
  });
  fc.assert(
    fc.property(fc.uniqueArray(tabArb, { selector: (each) => each.id, maxLength: 8 }), (drawn) => {
      const tabs: Tab[] = drawn.map(({ id, source, hidden, binding }) => ({
        id,
        name: "t",
        customName: undefined,
        binding,
        ...(source === "" && !hidden ? {} : { labels: { ...(source === "" ? {} : { source }), ...(hidden ? { hidden: "yes" } : {}) } }),
      }));
      const told = toResume(tabs);
      const expected = drawn
        .filter((each) => each.binding.kind !== "shell" && each.binding.running && !each.hidden)
        .map((each) => each.id);
      assert.deepEqual(told, expected);
      assert.equal(new Set(told).size, told.length);
    }),
  );
});

await test("live: each turn's end reports the session's cost so far, saying whether the conversation was taken up from a saved one", async () => {
  const sessionId = "8f0c2d1e-0000-4000-8000-000000000009";
  for (const resumed of [false, true]) {
    const reported: (readonly [number, boolean])[] = [];
    const { session, processes } = harness({
      ...(resumed ? { binding: { kind: "claude", sessionId, model: undefined, effort: undefined, permissionMode: undefined, running: false } } : {}),
      spent: (total, wasResumed) => {
        reported.push([total, wasResumed]);
      },
    });
    await session.send("Go", [], false);
    const [process] = processes;
    assert.ok(process !== undefined);
    process.emit(initMessage(sessionId, "none"));
    process.emit(
      sdkMessage({ type: "result", subtype: "success", is_error: false, result: "", session_id: sessionId, uuid: crypto.randomUUID(), queued_turn_count: 0, total_cost_usd: 1.25, duration_ms: 10 }),
    );
    await settle();
    assert.deepEqual(reported, [[1.25, resumed]]);
  }
});

await test("a session refused before its turn could run is not left marked running, so a restart does not try to carry it on", async () => {
  const changes: { running?: boolean }[] = [];
  const { session } = harness({
    account: { apiProvider: "bedrock" },
    onBinding: (change) => {
      changes.push(change);
    },
  });
  await session.send("Go", [], false).catch(() => undefined);
  await settle();
  const running = changes.filter((change) => change.running !== undefined).map((change) => change.running);
  assert.equal(running.at(-1), false);
});
