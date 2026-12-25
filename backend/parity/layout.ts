/* Stories of the workspace as this backend lives them, for the one in Kelp
   to live again (deskd/Layout/ParityTests.kelp). Printed as JSON. */
import fc from "fast-check";
import type { Edge, Tree } from "../src/layout/tree.ts";
import * as layout from "../src/layout/workspace.ts";
import { opsArbitrary, step, type Op } from "../test/workspace-ops.ts";

const edges: Readonly<Record<Edge, string>> = { right: "Right", below: "Below", left: "Left", above: "Above" };
const machines = ["forge", "work Mac", ""];
const finite = (value: number): number => (Number.isFinite(value) ? value : 0.25);

/* An operation as Kelp's JSON has a variant. */
const told = (op: Op): unknown => {
  switch (op.kind) {
    case "addProject": {
      return "AddProject";
    }
    case "openTab": {
      return { OpenTab: { project: op.pick, isClaude: op.claude, beside: op.beside ?? null, edge: edges[op.edge] } };
    }
    case "splitInto": {
      return { SplitInto: { tab: op.pick, beside: op.target, edge: edges[op.edge] } };
    }
    case "resize": {
      return { Resize: { branch: op.pick, ratio: op.ratio } };
    }
    case "reorderTabs": {
      return { ReorderTabs: { project: op.pick, keys: op.keys } };
    }
    case "renameTab": {
      return { RenameTab: { tab: op.pick, name: op.name } };
    }
    case "setSidebar": {
      return { SetSidebar: { width: op.width ?? null, isUnpinned: op.collapsed, folded: op.folded.map((name) => machines.indexOf(name)) } };
    }
    case "foldProject": {
      return { FoldProject: { project: op.pick, folding: op.folding } };
    }
    default: {
      return { [`${op.kind.slice(0, 1).toUpperCase()}${op.kind.slice(1)}`]: op.pick };
    }
  }
};

const plain = (op: Op): Op => {
  switch (op.kind) {
    case "resize": {
      return { ...op, ratio: finite(op.ratio) };
    }
    case "setSidebar": {
      return { ...op, width: op.width === undefined ? undefined : finite(op.width) };
    }
    default: {
      return op;
    }
  }
};

const tree = (node: Tree): string =>
  node.kind === "leaf"
    ? node.leaf
    : `${node.id}(${node.axis} ${node.ratio.toFixed(6)} ${tree(node.first)} ${tree(node.second)})`;

const shown = (workspace: layout.Workspace): readonly string[] => [
  ...workspace.projects.map(
    (project) =>
      `${project.id} ${project.folding} ${project.focusedTab ?? "-"} [${project.tabs.map((tab) => `${tab.id} ${tab.binding.kind} ${tab.customName ?? "-"}`).join("|")}]`,
  ),
  workspace.window.root === undefined ? "-" : tree(workspace.window.root),
  `${workspace.window.focused ?? "-"} ${workspace.window.zoomed ?? "-"}`,
  `${workspace.sidebar.width?.toFixed(6) ?? "-"} ${String(workspace.sidebar.collapsed)} [${workspace.sidebar.foldedMachines.join("|")}]`,
];

const idsOf = (op: Op, number: number): { next: () => string } => {
  const ids = [
    ...(op.kind === "addProject" ? [`project${String(number)}`] : []),
    ...(op.kind === "openTab" ? [`tab${String(number)}`] : []),
    `branch${String(number)}`,
  ];
  return { next: () => ids.shift() ?? "" };
};

const refusal = (change: layout.Change): string => {
  if (change.ok) {
    return "";
  }
  return change.refusal.kind === "notFound" ? `No such ${change.refusal.what}` : change.refusal.reason;
};

const stories = fc.sample(opsArbitrary, { numRuns: 150, seed: 1 }).map((drawn) => {
  const ops = drawn.map(plain);
  const lived = ops.reduce<{ workspace: layout.Workspace; steps: { op: unknown; refusal: string; after: readonly string[] }[] }>(
    ({ workspace, steps }, op, number) => {
      const change = step(workspace, op, idsOf(op, number));
      const next = change.ok ? change.workspace : workspace;
      return { workspace: next, steps: [...steps, { op: told(op), refusal: refusal(change), after: shown(next) }] };
    },
    { workspace: layout.emptyWorkspace, steps: [] },
  );
  return lived.steps;
});

process.stdout.write(JSON.stringify(stories));
