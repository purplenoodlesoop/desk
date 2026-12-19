import assert from "node:assert/strict";
import { test } from "node:test";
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

/* Two project cards side by side; the first holds a lone tab and a split of two. */
const desk = (): layout.Workspace => {
  const one = must(layout.addProject(layout.emptyWorkspace, { id: "a", folder: "/a", name: "a" }));
  const two = must(layout.addProject(one, { id: "b", folder: "/b", name: "b" }));
  const side = must(layout.openCard(two, "right", "branch-cards", { project: "b", beside: "a" }));
  const lone = must(layout.openTab(side, "a", tab("lone"), { kind: "alone" }, "x"));
  const left = must(layout.openTab(lone, "a", tab("left"), { kind: "alone" }, "y"));
  const split = must(layout.openTab(left, "a", tab("right"), { kind: "beside", target: "left", edge: "right" }, "split"));
  return must(layout.openTab(split, "b", tab("other"), { kind: "alone" }, "z"));
};

await test("zooming a tab alone in its card fills the window with it, and again brings the cards back", () => {
  const zoomed = must(layout.zoomTab(desk(), "lone"));
  assert.equal(zoomed.window.zoomed, "a");
  assert.equal(layout.findProject(zoomed, "a")?.focusedTab, "lone");
  const back = must(layout.zoomTab(zoomed, "lone"));
  assert.equal(back.window.zoomed, undefined);
});

await test("zooming a tab in a split fills the window with that tab alone", () => {
  const zoomed = must(layout.zoomTab(desk(), "left"));
  assert.equal(zoomed.window.zoomed, "a");
  assert.equal(layout.findProject(zoomed, "a")?.zoomedTab, "left");
  const back = must(layout.zoomTab(zoomed, "left"));
  assert.equal(back.window.zoomed, undefined);
  assert.equal(layout.findProject(back, "a")?.zoomedTab, undefined);
});

await test("hiding a tab takes it off the screen and keeps it: out of its split, or its card closed when it was alone", () => {
  const split = must(layout.hideTab(desk(), "right"));
  const a = layout.findProject(split, "a");
  assert.ok(a !== undefined);
  assert.deepEqual(layout.shownTabs(a), ["left"]);
  assert.ok(a.tabs.some((each) => each.id === "right"));

  const alone = must(layout.hideTab(must(layout.focusTab(desk(), "lone")), "lone"));
  assert.ok(!layout.shownProjects(alone).includes("a"));
  assert.equal(layout.findProject(alone, "a")?.tabs.some((each) => each.id === "lone"), true);

  assert.ok(!layout.hideTab(desk(), "lone").ok, "a tab off screen cannot be hidden");
});
