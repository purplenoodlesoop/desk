import assert from "node:assert/strict";
import { test } from "node:test";
import fc from "fast-check";
import { leaves, type Tree } from "../src/layout/tree.ts";
import type { Workspace } from "../src/layout/workspace.ts";
import { counter, opsArbitrary, remoteLeaves, step } from "./workspace-ops.ts";
import * as layout from "../src/layout/workspace.ts";

const branches = (tree: Tree): readonly Extract<Tree, { kind: "branch" }>[] =>
  tree.kind === "leaf" ? [] : [tree, ...branches(tree.first), ...branches(tree.second)];

const unique = (values: readonly string[]): boolean => new Set(values).size === values.length;

const violations = (workspace: Workspace): readonly string[] => {
  const { root, focused, zoomed } = workspace.window;
  const shown = root === undefined ? [] : leaves(root);
  const allBranches = root === undefined ? [] : branches(root);
  const tabIds = workspace.projects.flatMap((project) => project.tabs.map((tab) => tab.id));
  const remote: readonly string[] = remoteLeaves;
  return [
    ...(unique(shown) ? [] : ["a tab is on screen twice"]),
    ...(shown.every((id) => tabIds.includes(id) || remote.includes(id)) ? [] : ["the screen shows an unknown tab"]),
    ...((root === undefined ? focused === undefined : focused !== undefined && shown.includes(focused))
      ? []
      : ["the window does not have exactly one focused tab on screen"]),
    ...(zoomed === undefined || shown.includes(zoomed) ? [] : ["a tab off screen is zoomed"]),
    ...(unique(allBranches.map((branch) => branch.id)) ? [] : ["two dividers share an id"]),
    ...(allBranches.every((branch) => branch.ratio > 0 && branch.ratio < 1) ? [] : ["a ratio is outside (0, 1)"]),
    ...(unique(tabIds) ? [] : ["a tab is in two projects"]),
    ...(workspace.sidebar.width === undefined ||
    (workspace.sidebar.width >= layout.sidebarWidths.min && workspace.sidebar.width <= layout.sidebarWidths.max)
      ? []
      : ["the sidebar is wider or narrower than it may be"]),
    ...(unique(workspace.sidebar.foldedMachines) && !workspace.sidebar.foldedMachines.includes("")
      ? []
      : ["the sidebar folds a machine twice or one without a name"]),
    ...workspace.projects.flatMap((project) => {
      const strip = project.tabs.map((tab) => tab.id);
      return (strip.length === 0 ? project.focusedTab === undefined : project.focusedTab !== undefined && strip.includes(project.focusedTab))
        ? []
        : [`${project.id} does not have one last focused tab of its own`];
    }),
    ...(focused === undefined || remote.includes(focused) || workspace.projects.some((project) => project.focusedTab === focused)
      ? []
      : ["the focused tab is not its project's last focused tab"]),
  ];
};

const owners = (workspace: Workspace): ReadonlyMap<string, string> =>
  new Map(workspace.projects.flatMap((project) => project.tabs.map((tab) => [tab.id, project.id] as const)));

await test("any sequence of layout changes leaves valid trees, one focus, and tabs in their projects", () => {
  fc.assert(
    fc.property(opsArbitrary, (ops) => {
      const ids = counter("id");
      ops.reduce<Workspace>((workspace, op) => {
        const change = step(workspace, op, ids);
        const next = change.ok ? change.workspace : workspace;
        assert.deepEqual(violations(next), [], `after ${JSON.stringify(op)}`);
        const before = owners(workspace);
        for (const [tabId, projectId] of owners(next)) {
          const previous = before.get(tabId);
          assert.ok(previous === undefined || previous === projectId, "a tab left its project");
        }
        return next;
      }, layout.emptyWorkspace);
    }),
    { numRuns: 300 },
  );
});

await test("a program's labels are set and removed key by key, never left empty, and name the tab #ticket · role unless the owner named it", async () => {
  const { displayName } = await import("../src/rpc/convert.ts");
  const tab: layout.Tab = { id: "t", name: "Claude", customName: undefined, binding: { kind: "shell", command: undefined } };
  const base = layout.addProject(layout.emptyWorkspace, { id: "p", folder: "/p", name: "p" });
  assert.ok(base.ok);
  const opened = layout.openTab(base.workspace, "p", tab, { kind: "offscreen" }, "b");
  assert.ok(opened.ok);
  assert.equal(opened.workspace.window.root, undefined);
  const labelled = layout.setLabels(opened.workspace, "t", { ticket: "#12", role: "build", source: "loop" });
  assert.ok(labelled.ok);
  const found = layout.findTab(labelled.workspace, "t");
  assert.ok(found !== undefined);
  assert.equal(displayName(found), "#12 · build");
  assert.equal(displayName({ ...found, customName: "mine" }), "mine");
  const cleared = layout.setLabels(labelled.workspace, "t", { ticket: "", role: "", source: "" });
  assert.ok(cleared.ok);
  assert.equal(layout.findTab(cleared.workspace, "t")?.labels, undefined);
});

await test("a tab of another machine sits in a split beside this machine's: it replaces a tab of its own project and opens beside any other", () => {
  const ids = counter("id");
  const opened = [
    { kind: "addProject" },
    { kind: "openTab", pick: 0, claude: true, beside: undefined, edge: "right" },
  ] as const;
  const local = opened.reduce<Workspace>((workspace, op) => {
    const change = step(workspace, op, ids);
    return change.ok ? change.workspace : workspace;
  }, layout.emptyWorkspace);
  const mine = local.window.focused ?? "";
  const focus = (workspace: Workspace, tabId: string): Workspace => {
    const change = layout.focusTab(workspace, tabId, ids.next());
    assert.ok(change.ok);
    return change.workspace;
  };
  const beside = focus(local, "@forge/p1/r1");
  assert.deepEqual(layout.shownTabs(beside), [mine, "@forge/p1/r1"]);
  const replaced = focus(beside, "@forge/p1/r2");
  assert.deepEqual(layout.shownTabs(replaced), [mine, "@forge/p1/r2"]);
  const third = focus(replaced, "@work Mac/p1/r4");
  assert.deepEqual(layout.shownTabs(third), [mine, "@forge/p1/r2", "@work Mac/p1/r4"]);
  const split = layout.splitInto(third, mine, "@work Mac/p1/r4", "below", ids.next());
  assert.ok(split.ok);
  assert.equal(split.workspace.window.focused, mine);
  const hidden = layout.unsplit(split.workspace, "@forge/p1/r2");
  assert.ok(hidden.ok);
  assert.deepEqual(layout.shownTabs(hidden.workspace), ["@work Mac/p1/r4", mine]);
  assert.equal(layout.focusTab(hidden.workspace, "@forge/no-tab", ids.next()).ok, false);
});

await test("a hidden tab adds nothing to its project's marks: a finished ticket's session neither spins nor dots the project", async () => {
  const { workspaceSnapshot } = await import("../src/rpc/convert.ts");
  const { Activity, Attention } = await import("../src/gen/desk/v1/workspace_pb.js");
  const base = layout.addProject(layout.emptyWorkspace, { id: "p", folder: "/p", name: "p" });
  assert.ok(base.ok);
  const done: layout.Tab = { id: "done", name: "Claude", customName: undefined, binding: { kind: "shell", command: undefined } };
  const live: layout.Tab = { id: "live", name: "Claude", customName: undefined, binding: { kind: "shell", command: undefined } };
  const withDone = layout.openTab(base.workspace, "p", done, { kind: "offscreen" }, "b1");
  assert.ok(withDone.ok);
  const withLive = layout.openTab(withDone.workspace, "p", live, { kind: "offscreen" }, "b2");
  assert.ok(withLive.ok);
  const hidden = layout.setLabels(withLive.workspace, "done", { hidden: "yes" });
  assert.ok(hidden.ok);
  const since = new Date("2026-12-21T00:00:00Z");
  const snapshot = (workspace: Workspace) =>
    workspaceSnapshot(
      workspace,
      (id) => (id === "done" ? { kind: "unseen", since } : { kind: "none" }),
      (id) => (id === "done" ? Activity.WORKING : Activity.IDLE),
      [],
    ).projects[0];
  const quiet = snapshot(hidden.workspace);
  assert.equal(quiet?.working, 0);
  assert.equal(quiet?.attention, Attention.NONE);
  assert.equal(quiet?.tabs.length, 2);
  const shown = snapshot(withLive.workspace);
  assert.equal(shown?.working, 1);
  assert.equal(shown?.attention, Attention.UNSEEN);
});
