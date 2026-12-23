import assert from "node:assert/strict";
import { test } from "node:test";
import fc from "fast-check";
import { restAfterMs, toRest, type SessionNow } from "../src/host/rest.ts";

const tab = (id: string, now: Partial<SessionNow> = {}): SessionNow => ({ id, program: true, hidden: false, idle: true, ...now });

await test("a program's idle session keeps its process for a while, and a hidden one's stops at once", () => {
  const first = toRest([tab("waits"), tab("done", { hidden: true })], new Map(), 0);
  assert.deepEqual(first.stop, ["done"]);
  assert.deepEqual(toRest([tab("waits")], first.since, restAfterMs - 1).stop, []);
  assert.deepEqual(toRest([tab("waits")], first.since, restAfterMs).stop, ["waits"]);
});

await test("a session that worked in between starts its rest anew", () => {
  const first = toRest([tab("a")], new Map(), 0);
  const worked = toRest([tab("a", { idle: false })], first.since, 1000);
  assert.deepEqual(toRest([tab("a")], worked.since, restAfterMs).stop, []);
});

await test("neither the owner's session nor one at work is ever stopped", () => {
  const tabs = fc.array(fc.record({ id: fc.uuid(), program: fc.boolean(), hidden: fc.boolean(), idle: fc.boolean() }));
  fc.assert(
    fc.property(tabs, fc.nat(), (now, at) => {
      const { stop } = toRest(now, new Map(now.map((each) => [each.id, 0])), at);
      const stopped = now.filter((each) => stop.includes(each.id));
      assert.ok(stopped.every((each) => each.program && each.idle));
    }),
  );
});
