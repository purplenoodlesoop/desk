import assert from "node:assert/strict";
import { chmod, mkdtemp, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { test } from "node:test";
import { fileURLToPath } from "node:url";
import { createDesk } from "../src/desk.ts";
import { createBus } from "../src/events/bus.ts";
import { createImages } from "../src/host/images.ts";
import { pathsFrom } from "../src/host/paths.ts";
import * as layout from "../src/layout/workspace.ts";
import { openStore } from "../src/state/store.ts";
import { fakeSdk } from "./fake-sdk.ts";
import { subscription } from "./session-harness.ts";

const fakeAgent = fileURLToPath(new URL("fake-agent.ts", import.meta.url));

const cut = { sessionId: undefined, model: undefined, effort: undefined, permissionMode: undefined, running: true } as const;

await test("a turn cut by deskd's stop carries on at the next start, a Claude tab's and an agent's, though the sign-in and the agents are still being read", async () => {
  const home = await mkdtemp(join(tmpdir(), "desk-"));
  const paths = pathsFrom({ DESK_HOME: home });
  const claude = join(home, "claude");
  const status = { loggedIn: true, authMethod: "claude.ai", apiProvider: "firstParty", loginExpiresAt: "2099-01-10T10:26:25+02:00" };
  await writeFile(claude, `#!/bin/sh\nsleep 0.5\necho '${JSON.stringify(status)}'\n`);
  await chmod(claude, 0o755);
  await writeFile(
    paths.agents,
    JSON.stringify({ agents: [{ id: "fake", name: "Fake", command: process.execPath, args: [fakeAgent, "prompt"], signIn: "x" }] }),
  );

  const store = openStore(paths.database);
  const base = layout.addProject(layout.emptyWorkspace, { id: "p", folder: home, name: "p" });
  assert.ok(base.ok);
  const bindings: Readonly<Record<string, layout.Binding>> = { claude: { ...cut, kind: "claude" }, agent: { ...cut, kind: "agent", agentId: "fake" } };
  const workspace = Object.entries(bindings).reduce((now, [id, binding]) => {
    const next = layout.openTab(now, "p", { id, name: id, customName: undefined, binding }, { kind: "offscreen" }, `b-${id}`);
    assert.ok(next.ok);
    return next.workspace;
  }, base.workspace);
  store.save({ ...store.load(), workspace });

  const lines: string[] = [];
  const fake = fakeSdk(subscription);
  const desk = createDesk({
    store,
    bus: createBus({ capacity: 1000, byteBudget: 1024 * 1024, start: 0n }),
    sdk: fake.sdk,
    env: { PATH: process.env["PATH"] ?? "" },
    agentPath: () => [],
    shell: "/bin/sh",
    shells: { attach: () => assert.fail("no shell tab"), keepOnly: () => Promise.resolve() },
    claude: () => Promise.resolve(claude),
    ownToken: false,
    images: createImages(paths.images),
    paths,
    log: (line) => {
      lines.push(line);
    },
    now: () => new Date(),
  });
  try {
    desk.start();
    await desk.resumeInterrupted();
    assert.deepEqual(
      lines.filter((line) => line.includes("carry on")).toSorted(),
      ["agent", "claude"].map((id) => `tab ${id}: its turn was cut by the restart; told to carry on`),
    );
  } finally {
    desk.shutdown();
    store.close();
    await rm(home, { recursive: true, force: true });
  }
});
