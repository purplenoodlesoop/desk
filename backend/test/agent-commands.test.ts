import assert from "node:assert/strict";
import { test } from "node:test";
import { commandsUnder, parsePs, treeOf } from "../src/agent/commands.ts";

const ps = [
  "    1     0 16-17:29:18 /sbin/launchd",
  "74202     1 50:00 node deskd",
  "74288 74202 49:55 opencode acp",
  "74289 74288 49:55 .opencode-wrapped serve --stdio --port 0",
  "77279 74289 35:28 opencode-pty daemon --runtime-dir /tmp/x",
  "86830 77279 05:06 bash -c maigret baldr --html --csv -fo ./reports 2>&1 | tail -40",
  "86864 86830 04:54 /mi-vetting/.venv/bin/python3 /mi-vetting/.venv/bin/maigret baldr --html",
  "90000 74202 01:00 sh -c echo another tab's command",
].join("\n");

await test("the commands an agent left running are found under its process, outermost shell only, with how long they have run", () => {
  const now = new Date("2026-12-19T07:22:08Z");
  const runs = commandsUnder(parsePs(ps), 74_288, now);
  assert.deepEqual(
    runs.map((run) => [run.id, run.command, run.startedAt.toISOString()]),
    [["proc:86830", "maigret baldr --html --csv -fo ./reports 2>&1 | tail -40", "2026-12-19T07:17:02.000Z"]],
  );
  assert.deepEqual(treeOf(parsePs(ps), 86_830), [86_864, 86_830]);
  assert.equal(parsePs(ps)[0]?.seconds, 16 * 86_400 + 17 * 3600 + 29 * 60 + 18);
});
