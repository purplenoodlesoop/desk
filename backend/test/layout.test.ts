import assert from "node:assert/strict";
import { test } from "node:test";
import fc from "fast-check";
import { leaves, type Tree } from "../src/layout/tree.ts";
import type { Workspace } from "../src/layout/workspace.ts";
import { counter, opsArbitrary, step } from "./workspace-ops.ts";
import * as layout from "../src/layout/workspace.ts";

const branches = (tree: Tree): readonly Extract<Tree, { kind: "branch" }>[] =>
  tree.kind === "leaf" ? [] : [tree, ...branches(tree.first), ...branches(tree.second)];

const unique = (values: readonly string[]): boolean => new Set(values).size === values.length;

const violations = (workspace: Workspace): readonly string[] => {
  const { root, focused, zoomed } = workspace.window;
  const shown = root === undefined ? [] : leaves(root);
  const allBranches = root === undefined ? [] : branches(root);
  const tabIds = workspace.projects.flatMap((project) => project.tabs.map((tab) => tab.id));
  return [
    ...(unique(shown) ? [] : ["a tab is on screen twice"]),
    ...(shown.every((id) => tabIds.includes(id)) ? [] : ["the screen shows an unknown tab"]),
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
    ...workspace.projects.flatMap((project) => {
      const strip = project.tabs.map((tab) => tab.id);
      return (strip.length === 0 ? project.focusedTab === undefined : project.focusedTab !== undefined && strip.includes(project.focusedTab))
        ? []
        : [`${project.id} does not have one last focused tab of its own`];
    }),
    ...(focused === undefined || workspace.projects.some((project) => project.focusedTab === focused)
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
