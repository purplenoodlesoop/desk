import { create } from "@bufbuild/protobuf";
import assert from "node:assert/strict";
import { mkdtempSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { test } from "node:test";
import fc from "fast-check";
import type { Queue } from "../src/claude/queue.ts";
import type { Binding, Tab, Workspace } from "../src/layout/workspace.ts";
import { ItemSchema, type Item } from "../src/gen/desk/v1/claude_pb.js";
import { openStore, type Draft, type Stored } from "../src/state/store.ts";
import type { Spend } from "../src/status/spend.ts";
import { opsArbitrary, run } from "./workspace-ops.ts";

const text = fc.string({ maxLength: 40 });

const maybe = <T>(arbitrary: fc.Arbitrary<T>): fc.Arbitrary<T | undefined> => fc.option(arbitrary, { nil: undefined });

const plain = { noNullPrototype: true } as const;

const attachment = fc.record({ mediaType: fc.constantFrom("image/png", "image/jpeg"), file: fc.stringMatching(/^[0-9a-f]{8,64}$/u) }, plain);

const claudeBinding = fc.record({
  kind: fc.constant("claude" as const),
  sessionId: maybe(fc.uuid()),
  model: maybe(text),
  effort: maybe(fc.constantFrom("low", "high", "max")),
  permissionMode: maybe(fc.constantFrom("default", "plan", "auto")),
  running: fc.boolean(),
}, plain);

const agentBinding = fc.record({
  kind: fc.constant("agent" as const),
  agentId: fc.constantFrom("opencode", "omp"),
  sessionId: maybe(fc.string({ minLength: 1, maxLength: 30 })),
  model: maybe(text),
  effort: maybe(fc.constantFrom("high", "max")),
  permissionMode: maybe(fc.constantFrom("bypassPermissions", "default")),
  running: fc.boolean(),
}, plain);

const shellBinding = fc.record({ kind: fc.constant("shell" as const), command: maybe(text) }, plain);

const draft: fc.Arbitrary<Draft> = fc
  .record({ text, images: fc.array(attachment, { maxLength: 3 }) }, plain)
  .filter((value) => value.text !== "" || value.images.length > 0);

const queue: fc.Arbitrary<Queue> = fc.uniqueArray(
  fc.record({ id: fc.uuid(), text, images: fc.array(attachment, { maxLength: 2 }) }, plain),
  { minLength: 1, maxLength: 4, selector: (message) => message.id },
);

type Extras = {
  readonly names: readonly (string | undefined)[];
  readonly claude: readonly Extract<Binding, { kind: "claude" | "agent" }>[];
  readonly shell: readonly Extract<Binding, { kind: "shell" }>[];
  readonly drafts: readonly (Draft | undefined)[];
  readonly queues: readonly (Queue | undefined)[];
  readonly spends: readonly (Spend | undefined)[];
  readonly labelled: readonly (Pick<Tab, "labels" | "instructions" | "cwd"> | undefined)[];
};

const extras: fc.Arbitrary<Extras> = fc.record({
  names: fc.array(maybe(text), { maxLength: 60 }),
  claude: fc.array(fc.oneof(claudeBinding, agentBinding), { maxLength: 60 }),
  shell: fc.array(shellBinding, { maxLength: 60 }),
  drafts: fc.array(maybe(draft), { maxLength: 60 }),
  queues: fc.array(maybe(queue), { maxLength: 60 }),
  labelled: fc.array(
    maybe(
      fc.record(
        {
          labels: fc.dictionary(fc.stringMatching(/^[A-Za-z0-9][A-Za-z0-9_.-]{0,11}$/u), fc.string({ minLength: 1, maxLength: 20 }), {
            minKeys: 1,
            maxKeys: 5,
            noNullPrototype: true,
          }),
          instructions: fc.string({ minLength: 1, maxLength: 80 }),
          cwd: fc.string({ minLength: 1, maxLength: 40 }),
        },
        { requiredKeys: [], noNullPrototype: true },
      ),
    ),
    { maxLength: 60 },
  ),
  spends: fc.array(
    maybe(
      fc.record({
        week: text,
        spent: fc.double({ min: 0, max: 1e6, noNaN: true }),
        seen: maybe(fc.double({ min: 0, max: 1e6, noNaN: true })),
      }, { noNullPrototype: true }),
    ),
    { maxLength: 60 },
  ),
});

const decorate = (workspace: Workspace, more: Extras): Stored => {
  const tabIds = workspace.projects.flatMap((project) => project.tabs.map((tab) => tab.id));
  const bindingFor = (binding: Binding, index: number): Binding =>
    binding.kind === "claude" ? (more.claude[index] ?? binding) : (more.shell[index] ?? binding);
  const decorated: Workspace = {
    ...workspace,
    projects: workspace.projects.map((project) => ({
      ...project,
      tabs: project.tabs.map((tab) => {
        const index = tabIds.indexOf(tab.id);
        return { ...tab, customName: more.names[index], binding: bindingFor(tab.binding, index), ...more.labelled[index] };
      }),
    })),
  };
  const claudeTabs = decorated.projects.flatMap((project) => project.tabs).filter((tab) => tab.binding.kind !== "shell");
  return {
    workspace: decorated,
    drafts: new Map(claudeTabs.flatMap((tab, index) => {
      const value = more.drafts[index];
      return value === undefined ? [] : [[tab.id, value] as const];
    })),
    queues: new Map(claudeTabs.flatMap((tab, index) => {
      const value = more.queues[index];
      return value === undefined ? [] : [[tab.id, value.map((message) => ({ ...message, id: `${tab.id}-${message.id}` }))] as const];
    })),
    spends: new Map(["*", ...claudeTabs.map((tab) => tab.id)].flatMap((owner, index) => {
      const value = more.spends[index];
      return value === undefined ? [] : [[owner, value] as const];
    })),
  };
};

await test("any workspace saved and loaded again is unchanged, on a fresh database after the migrations run", () => {
  const dir = mkdtempSync(join(tmpdir(), "deskd-state-"));
  try {
    fc.assert(
      fc.property(opsArbitrary, extras, fc.nat(), (ops, more, seed) => {
        const stored = decorate(run(ops), more);
        const file = join(dir, `desk-${seed}-${Math.random().toString(36).slice(2)}.sqlite`);
        const store = openStore(file);
        store.save(stored);
        assert.deepStrictEqual(store.load(), stored);
        store.close();
        const reopened = openStore(file);
        assert.deepStrictEqual(reopened.load(), stored);
        reopened.save(reopened.load());
        assert.deepStrictEqual(reopened.load(), stored);
        reopened.close();
      }),
      { numRuns: 60 },
    );
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});

const said = (id: string, words: string, images: readonly string[] = []): Item =>
  create(ItemSchema, { id, content: { case: "userText", value: words }, userImageCount: images.length, userImageKeys: [...images] });

await test("an agent's conversation is kept item by item, survives every save of the workspace, and goes when its tab does", () => {
  const dir = mkdtempSync(join(tmpdir(), "deskd-state-"));
  try {
    const file = join(dir, "desk.sqlite");
    const store = openStore(file);
    store.conversations.write("a", [
      { position: 0, item: said("1", "hello", ["shot"]) },
      { position: 1, item: said("2", "half") },
    ]);
    store.conversations.write("b", [{ position: 0, item: said("1", "other tab") }]);
    store.conversations.write("a", [{ position: 1, item: said("2", "half, then whole") }]);
    store.save(store.load());
    store.close();
    const reopened = openStore(file);
    assert.deepEqual(reopened.conversations.read("a"), [said("1", "hello", ["shot"]), said("2", "half, then whole")]);
    assert.deepEqual([...reopened.conversations.tabs()].toSorted(), ["a", "b"]);
    assert.deepEqual(reopened.conversations.images(), ["shot"]);
    reopened.conversations.keepOnly(["b"]);
    assert.deepEqual([...reopened.conversations.tabs()], ["b"]);
    reopened.conversations.keepOnly([]);
    assert.equal(reopened.conversations.tabs().size, 0);
    reopened.close();
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});
