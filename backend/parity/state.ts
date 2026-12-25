/* Databases as this backend writes them, one after its migrations and one
   from before the window held tabs, and what it reads in them, for the one in
   Kelp to take over (deskd/State/StoreTests.kelp). The files go into the
   folder named by the argument. */
import { create } from "@bufbuild/protobuf";
import Database from "better-sqlite3";
import fc from "fast-check";
import { join } from "node:path";
import { ItemSchema, type Item } from "../src/gen/desk/v1/claude_pb.js";
import type { Tree } from "../src/layout/tree.ts";
import type { Binding, Tab } from "../src/layout/workspace.ts";
import { openStore, type Stored } from "../src/state/store.ts";
import { opsArbitrary, run } from "../test/workspace-ops.ts";

const folder = process.argv[2] ?? ".";

const orNull = <T>(value: T | undefined): T | null => value ?? null;

const bindings: readonly Binding[] = [
  { kind: "claude", sessionId: "s1", model: "opus", effort: "high", permissionMode: "plan", running: true },
  { kind: "claude", sessionId: undefined, model: undefined, effort: undefined, permissionMode: undefined, running: false },
  { kind: "agent", agentId: "kiro", sessionId: "s2", model: "auto", effort: undefined, permissionMode: "bypassPermissions", running: true },
  { kind: "shell", command: "claude auth login" },
  { kind: "shell", command: undefined },
];

const decorate = (tab: Tab, index: number): Tab => ({
  ...tab,
  binding: bindings[index % bindings.length] ?? tab.binding,
  ...(index % 3 === 0 ? { customName: `named ${String(index)} «ё»` } : {}),
  ...(index % 4 === 0 ? { labels: { source: "loop", ticket: String(index) }, instructions: "Be brief.\n", cwd: "/elsewhere" } : {}),
});

const image = (index: number) => ({ mediaType: "image/png", file: String(index).repeat(64) });

const storedOf = (seed: number): Stored => {
  const [ops] = fc.sample(opsArbitrary, { numRuns: 1, seed });
  const workspace = run(ops ?? []);
  const ids = workspace.projects.flatMap((project) => project.tabs.map((tab) => tab.id));
  return {
    workspace: {
      ...workspace,
      projects: workspace.projects.map((project) => ({ ...project, tabs: project.tabs.map((tab) => decorate(tab, ids.indexOf(tab.id))) })),
    },
    drafts: new Map(ids.filter((_, index) => index % 2 === 0).map((id, index) => [id, { text: index === 0 ? "" : `draft ${id}`, images: [image(1), image(2)] }])),
    queues: new Map(
      ids
        .filter((_, index) => index % 3 === 1)
        .map((id) => [id, [{ id: `${id}-b`, text: "first", images: [image(3)] }, { id: `${id}-a`, text: "second", images: [] }]]),
    ),
    spends: new Map([
      ["*", { week: "2026-12-19T22:00:00.000Z", spent: 4.25, seen: undefined }],
      ...ids.slice(0, 2).map((id) => [id, { week: "2026-12-19T22:00:00.000Z", spent: 1.5, seen: 2 }] as const),
    ]),
  };
};

/* What it reads, as Kelp's JSON has the rows. */
const told = (stored: Stored): unknown => {
  const tree = (node: Tree): unknown =>
    node.kind === "leaf"
      ? { Leaf: node.leaf }
      : { Branch: { id: node.id, axis: node.axis === "row" ? "Row" : "Column", ratio: node.ratio, first: tree(node.first), second: tree(node.second) } };
  const images = (all: readonly { mediaType: string; file: string }[]) => all.map((each) => ({ mediaType: each.mediaType, key: each.file }));
  const kind = (binding: Binding): unknown => {
    if (binding.kind === "shell") {
      return { Shell: { command: orNull(binding.command) } };
    }
    const session = {
      id: orNull(binding.sessionId),
      model: orNull(binding.model),
      effort: orNull(binding.effort),
      permissionMode: orNull(binding.permissionMode),
      isRunning: binding.running,
    };
    return binding.kind === "claude" ? { Claude: session } : { Agent: { agent: binding.agentId, session } };
  };
  return {
    workspace: {
      projects: stored.workspace.projects.map((project) => ({
        id: project.id,
        folder: project.folder,
        name: project.name,
        tabs: project.tabs.map((tab) => ({
          id: tab.id,
          name: tab.name,
          ownName: orNull(tab.customName),
          kind: kind(tab.binding),
          labels: tab.labels ?? {},
          instructions: orNull(tab.instructions),
          folder: orNull(tab.cwd),
        })),
        focused: orNull(project.focusedTab),
        folding: project.folding,
      })),
      window: {
        root: stored.workspace.window.root === undefined ? null : tree(stored.workspace.window.root),
        focused: orNull(stored.workspace.window.focused),
        zoomed: orNull(stored.workspace.window.zoomed),
      },
      sidebar: {
        width: orNull(stored.workspace.sidebar.width),
        isUnpinned: stored.workspace.sidebar.collapsed,
        foldedMachines: stored.workspace.sidebar.foldedMachines,
      },
    },
    drafts: [...stored.drafts].map(([of, draft]) => ({ of, value: { text: draft.text, images: images(draft.images) } })),
    queues: [...stored.queues].map(([of, queue]) => ({ of, value: queue.map((each) => ({ ...each, images: images(each.images) })) })),
    spends: [...stored.spends].map(([of, each]) => ({ of, value: { ...each, seen: orNull(each.seen) } })),
  };
};

const said = (id: string, words: string, keys: readonly string[]): Item =>
  create(ItemSchema, { id, content: { case: "userText", value: words }, userImageCount: keys.length, userImageKeys: [...keys] });

const readBack = (name: string): { name: string; read: unknown } => {
  const store = openStore(join(folder, name));
  const stored = store.load();
  store.close();
  return { name, read: told(stored) };
};

const written = [2, 3, 4, 5, 6].map((seed) => {
  const name = `state-${String(seed)}.sqlite`;
  const store = openStore(join(folder, name));
  store.save(storedOf(seed));
  store.conversations.write("a", [
    { position: 1, item: said("2", "half, then whole", []) },
    { position: 0, item: said("1", "hello", ["shot"]) },
  ]);
  store.conversations.write("b", [{ position: 0, item: said("1", "other tab", []) }]);
  store.close();
  return readBack(name);
});

/* As it was before 0003: the window splits projects, and each has splits. */
const before = "state-before.sqlite";
openStore(join(folder, before)).close();
const sqlite = new Database(join(folder, before));
sqlite.exec(`
  INSERT INTO projects (id, folder, name, position, focused_tab, zoomed_tab) VALUES
    ('a', '/a', 'a', 0, 'a2', NULL), ('b', '/b', 'b', 1, 'b1', 'b1'), ('c', '/c', 'c', 2, 'c1', NULL), ('empty', '/e', 'e', 3, NULL, NULL);
  INSERT INTO tabs (id, project_id, position, kind, name) VALUES
    ('a1', 'a', 0, 'claude', 'a1'), ('a2', 'a', 1, 'claude', 'a2'), ('a3', 'a', 2, 'shell', 'a3'), ('b1', 'b', 0, 'claude', 'b1'), ('c1', 'c', 0, 'claude', 'c1');
  INSERT INTO split_nodes (id, owner, parent, slot, kind, axis, ratio, leaf) VALUES
    ('cards', 'window', NULL, 0, 'branch', 'column', 0.4, NULL),
    ('top', 'window', 'cards', 0, 'branch', 'row', 0.5, NULL),
    ('window/a', 'window', 'top', 0, 'leaf', NULL, NULL, 'a'),
    ('window/empty', 'window', 'top', 1, 'leaf', NULL, NULL, 'empty'),
    ('window/b', 'window', 'cards', 1, 'leaf', NULL, NULL, 'b'),
    ('in-a', 'a', NULL, 0, 'branch', 'row', 0.5, NULL),
    ('a/a1', 'a', 'in-a', 0, 'leaf', NULL, NULL, 'a1'),
    ('a/a2', 'a', 'in-a', 1, 'leaf', NULL, NULL, 'a2');
  INSERT INTO window_layout (id, focused_project, zoomed_project, sidebar_width) VALUES (1, 'b', 'b', 220);
`);
sqlite.close();

process.stdout.write(JSON.stringify([...written, readBack(before)]));
