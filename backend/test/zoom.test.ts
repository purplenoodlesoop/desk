import assert from "node:assert/strict";
import { test } from "node:test";
import { leaves } from "../src/layout/tree.ts";
import * as layout from "../src/layout/workspace.ts";

const claude: layout.Binding = {
  kind: "claude",
  sessionId: undefined,
  model: undefined,
  effort: undefined,
  permissionMode: undefined,
  running: false,
};

const must = (change: layout.Change): layout.Workspace => {
  assert.ok(change.ok);
  return change.workspace;
};

const tab = (id: string): layout.Tab => ({ id, name: id, customName: undefined, binding: claude });

/* Project a's "left" and "right" split side by side, b's "other" beside them; a's "lone" off screen. */
const desk = (): layout.Workspace => {
  const one = must(layout.addProject(layout.emptyWorkspace, { id: "a", folder: "/a", name: "a" }));
  const two = must(layout.addProject(one, { id: "b", folder: "/b", name: "b" }));
  const lone = must(layout.openTab(two, "a", tab("lone"), { kind: "alone" }, "x"));
  const left = must(layout.openTab(lone, "a", tab("left"), { kind: "alone" }, "y"));
  const split = must(layout.openTab(left, "a", tab("right"), { kind: "beside", target: "left", edge: "right" }, "split"));
  return must(layout.openTab(split, "b", tab("other"), { kind: "alone" }, "z"));
};

await test("the screen is one split of tabs from any project: a tab of another project opens beside, a tab of the same project takes the focused tab's place", () => {
  const start = desk();
  assert.deepEqual(layout.shownTabs(start), ["left", "right", "other"]);
  assert.deepEqual(layout.shownProjects(start), ["a", "b"]);
  const switched = must(layout.focusTab(must(layout.focusTab(start, "right", "n1")), "lone", "n2"));
  assert.deepEqual(layout.shownTabs(switched), ["left", "lone", "other"]);
  assert.equal(switched.window.focused, "lone");
  assert.equal(layout.findProject(switched, "a")?.focusedTab, "lone");
});

await test("zooming a tab fills the window with it, and again brings the split back", () => {
  const zoomed = must(layout.zoomTab(desk(), "left", "n"));
  assert.equal(zoomed.window.zoomed, "left");
  assert.equal(zoomed.window.focused, "left");
  const back = must(layout.zoomTab(zoomed, "left", "n"));
  assert.equal(back.window.zoomed, undefined);
  assert.deepEqual(layout.shownTabs(back), ["left", "right", "other"]);
});

await test("hiding takes tabs off the screen and keeps them: one tab, or every tab of a project", () => {
  const one = must(layout.hideTab(desk(), "right"));
  assert.deepEqual(layout.shownTabs(one), ["left", "other"]);
  assert.equal(layout.findProject(one, "a")?.tabs.some((each) => each.id === "right"), true);
  assert.ok(!layout.hideTab(desk(), "lone").ok, "a tab off screen cannot be hidden");

  const all = must(layout.hideProject(desk(), "a"));
  assert.deepEqual(layout.shownTabs(all), ["other"]);
  assert.equal(all.window.focused, "other");
  assert.equal(layout.findProject(all, "a")?.tabs.length, 3);
});

const branch = (id: string, first: string, second: string) =>
  ({ kind: "branch", id, axis: "row", ratio: 0.5, first: { kind: "leaf", leaf: first }, second: { kind: "leaf", leaf: second } }) as const;

const project = (id: string, tabs: readonly string[], focused: string | undefined, splits: layout.LegacyProject["splits"]) =>
  ({ id, folder: `/${id}`, name: id, tabs: tabs.map(tab), focusedTab: focused, zoomedTab: undefined, folding: "auto", splits }) as const;

await test("an old workspace comes over with its screen as it was: each project card becomes the tabs it showed", () => {
  const migrated = layout.fromLegacy({
    projects: [
      project("a", ["a1", "a2", "a3"], "a2", [branch("in-a", "a1", "a2")]),
      project("b", ["b1"], "b1", []),
      project("c", ["c1"], "c1", []),
      project("empty", [], undefined, []),
    ],
    root: { kind: "branch", id: "cards", axis: "column", ratio: 0.4, first: branch("top", "a", "empty"), second: { kind: "leaf", leaf: "b" } },
    focusedProject: "b",
    zoomedProject: undefined,
    sidebar: { width: 220, collapsed: false, foldedMachines: [] },
  });
  assert.ok(migrated.window.root !== undefined);
  assert.deepEqual(leaves(migrated.window.root), ["a1", "a2", "b1"]);
  assert.equal(migrated.window.root.kind === "branch" ? migrated.window.root.ratio : undefined, 0.4);
  assert.equal(migrated.window.focused, "b1");
  assert.equal(migrated.sidebar.width, 220);
  assert.deepEqual(
    migrated.projects.map((each) => each.tabs.length),
    [3, 1, 1, 0],
  );
});
