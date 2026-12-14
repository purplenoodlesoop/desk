import assert from "node:assert/strict";
import { test } from "node:test";
import fc from "fast-check";
import { leaves, type Tree } from "../src/layout/tree.ts";
import { shownTabs, type Workspace } from "../src/layout/workspace.ts";
import { counter, opsArbitrary, step } from "./workspace-ops.ts";
import * as layout from "../src/layout/workspace.ts";

const branches = (tree: Tree): readonly Extract<Tree, { kind: "branch" }>[] =>
  tree.kind === "leaf" ? [] : [tree, ...branches(tree.first), ...branches(tree.second)];

const unique = (values: readonly string[]): boolean => new Set(values).size === values.length;

const violations = (workspace: Workspace): readonly string[] => {
  const projectIds = new Set(workspace.projects.map((project) => project.id));
  const { root, focused, zoomed } = workspace.window;
  const cards = root === undefined ? [] : leaves(root);
  const trees = [...(root === undefined ? [] : [root]), ...workspace.projects.flatMap((project) => project.splits)];
  const allBranches = trees.flatMap(branches);
  const tabIds = workspace.projects.flatMap((project) => project.tabs.map((tab) => tab.id));
  return [
    ...(unique(cards) ? [] : ["a project is shown in two cards"]),
    ...(cards.every((id) => projectIds.has(id)) ? [] : ["a card shows an unknown project"]),
    ...((root === undefined ? focused === undefined : focused !== undefined && cards.includes(focused))
      ? []
      : ["the window does not have exactly one focused card"]),
    ...(zoomed === undefined || cards.includes(zoomed) ? [] : ["a hidden card is zoomed"]),
    ...(unique(allBranches.map((branch) => branch.id)) ? [] : ["two dividers share an id"]),
    ...(allBranches.every((branch) => branch.ratio > 0 && branch.ratio < 1) ? [] : ["a ratio is outside (0, 1)"]),
    ...(unique(tabIds) ? [] : ["a tab is in two strips"]),
    ...(workspace.sidebar.width === undefined ||
    (workspace.sidebar.width >= layout.sidebarWidths.min && workspace.sidebar.width <= layout.sidebarWidths.max)
      ? []
      : ["the sidebar is wider or narrower than it may be"]),
    ...workspace.projects.flatMap((project) => {
      const strip = project.tabs.map((tab) => tab.id);
      const split = project.splits.flatMap(leaves);
      return [
        ...(unique(split) ? [] : [`a tab of ${project.id} is in two splits`]),
        ...(split.every((id) => strip.includes(id)) ? [] : [`a split of ${project.id} holds a tab of another project`]),
        ...(project.splits.every((tree) => leaves(tree).length >= 2) ? [] : [`a split of ${project.id} holds one tab`]),
        ...((strip.length === 0 ? project.focusedTab === undefined : project.focusedTab !== undefined && strip.includes(project.focusedTab))
          ? []
          : [`${project.id} does not have exactly one focused tab`]),
        ...(project.zoomedTab === undefined || shownTabs(project).includes(project.zoomedTab)
          ? []
          : [`${project.id} zooms a tab that is not shown`]),
      ];
    }),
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
