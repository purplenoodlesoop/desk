import fc from "fast-check";
import type { Edge, Tree } from "../src/layout/tree.ts";
import * as layout from "../src/layout/workspace.ts";

export type Op =
  | { readonly kind: "addProject" }
  | { readonly kind: "removeProject"; readonly pick: number }
  | { readonly kind: "showProject"; readonly pick: number }
  | { readonly kind: "openCard"; readonly edge: Edge; readonly project: number | undefined; readonly beside: number | undefined }
  | { readonly kind: "closeCard"; readonly pick: number }
  | { readonly kind: "focusCard"; readonly pick: number }
  | { readonly kind: "zoomCard"; readonly pick: number }
  | { readonly kind: "openTab"; readonly pick: number; readonly claude: boolean; readonly beside: number | undefined; readonly edge: Edge }
  | { readonly kind: "closeTab"; readonly pick: number }
  | { readonly kind: "focusTab"; readonly pick: number }
  | { readonly kind: "zoomTab"; readonly pick: number }
  | { readonly kind: "splitInto"; readonly pick: number; readonly target: number; readonly edge: Edge }
  | { readonly kind: "unsplit"; readonly pick: number }
  | { readonly kind: "resize"; readonly pick: number; readonly ratio: number }
  | { readonly kind: "reorderTabs"; readonly pick: number; readonly keys: readonly number[] }
  | { readonly kind: "renameTab"; readonly pick: number; readonly name: string }
  | { readonly kind: "setSidebar"; readonly width: number | undefined; readonly collapsed: boolean }
  | { readonly kind: "foldProject"; readonly pick: number; readonly folding: layout.Folding };

const pick = fc.nat({ max: 50 });

const edge = fc.constantFrom<Edge>("right", "below", "left", "above");

const tabSpec = fc.record({ pick, claude: fc.boolean(), beside: fc.option(pick, { nil: undefined }), edge });

export const opArbitrary: fc.Arbitrary<Op> = fc.oneof(
  { weight: 6, arbitrary: fc.constant<Op>({ kind: "addProject" }) },
  { weight: 1, arbitrary: pick.map<Op>((value) => ({ kind: "removeProject", pick: value })) },
  { weight: 2, arbitrary: pick.map<Op>((value) => ({ kind: "showProject", pick: value })) },
  {
    weight: 4,
    arbitrary: fc
      .record({ edge, project: fc.option(pick, { nil: undefined }), beside: fc.option(pick, { nil: undefined }) })
      .map<Op>((value) => ({ kind: "openCard", ...value })),
  },
  { weight: 2, arbitrary: pick.map<Op>((value) => ({ kind: "closeCard", pick: value })) },
  { weight: 2, arbitrary: pick.map<Op>((value) => ({ kind: "focusCard", pick: value })) },
  { weight: 2, arbitrary: pick.map<Op>((value) => ({ kind: "zoomCard", pick: value })) },
  { weight: 12, arbitrary: tabSpec.map<Op>((value) => ({ kind: "openTab", ...value })) },
  { weight: 2, arbitrary: pick.map<Op>((value) => ({ kind: "closeTab", pick: value })) },
  { weight: 2, arbitrary: pick.map<Op>((value) => ({ kind: "focusTab", pick: value })) },
  { weight: 2, arbitrary: pick.map<Op>((value) => ({ kind: "zoomTab", pick: value })) },
  { weight: 6, arbitrary: fc.record({ pick, target: pick, edge }).map<Op>((value) => ({ kind: "splitInto", ...value })) },
  { weight: 2, arbitrary: pick.map<Op>((value) => ({ kind: "unsplit", pick: value })) },
  { weight: 2, arbitrary: fc.record({ pick, ratio: fc.double() }).map<Op>((value) => ({ kind: "resize", ...value })) },
  {
    weight: 2,
    arbitrary: fc.record({ pick, keys: fc.array(fc.nat(), { maxLength: 20 }) }).map<Op>((value) => ({ kind: "reorderTabs", ...value })),
  },
  { weight: 1, arbitrary: fc.record({ pick, name: fc.string({ maxLength: 12 }) }).map<Op>((value) => ({ kind: "renameTab", ...value })) },
  {
    weight: 1,
    arbitrary: fc
      .record({ width: fc.option(fc.double(), { nil: undefined }), collapsed: fc.boolean() })
      .map<Op>((value) => ({ kind: "setSidebar", ...value })),
  },
  {
    weight: 2,
    arbitrary: fc
      .record({ pick, folding: fc.constantFrom<layout.Folding>("auto", "open", "closed") })
      .map<Op>((value) => ({ kind: "foldProject", ...value })),
  },
);

const at = <T>(items: readonly T[], index: number): T | undefined =>
  items.length === 0 ? undefined : items[index % items.length];

const permute = (ids: readonly string[], keys: readonly number[]): readonly string[] =>
  ids
    .map((id, index) => ({ id, key: keys[index] ?? index }))
    .toSorted((a, b) => a.key - b.key)
    .map((entry) => entry.id);

export type Ids = { readonly next: () => string };

export const counter = (prefix: string): Ids => {
  const state = { count: 0 };
  return {
    next: () => {
      state.count += 1;
      return `${prefix}${state.count}`;
    },
  };
};

const branchIdsOf = (workspace: layout.Workspace): readonly string[] => {
  const collect = (tree: Tree): readonly string[] =>
    tree.kind === "leaf" ? [] : [tree.id, ...collect(tree.first), ...collect(tree.second)];
  return [
    ...(workspace.window.root === undefined ? [] : collect(workspace.window.root)),
    ...workspace.projects.flatMap((project) => project.splits.flatMap(collect)),
  ];
};

export const step = (workspace: layout.Workspace, op: Op, ids: Ids): layout.Change => {
  const projects = workspace.projects;
  const project = (index: number): string => at(projects, index)?.id ?? "missing";
  const tabs = layout.allTabs(workspace);
  const tab = (index: number): string => at(tabs, index)?.id ?? "missing";
  switch (op.kind) {
    case "addProject": {
      const id = ids.next();
      return layout.addProject(workspace, { id, folder: `/work/${id}`, name: id });
    }
    case "removeProject": {
      return layout.removeProject(workspace, project(op.pick));
    }
    case "showProject": {
      return layout.showProject(workspace, project(op.pick));
    }
    case "openCard": {
      return layout.openCard(workspace, op.edge, ids.next(), {
        project: op.project === undefined ? undefined : project(op.project),
        beside: op.beside === undefined ? undefined : project(op.beside),
      });
    }
    case "closeCard": {
      return layout.closeCard(workspace, project(op.pick));
    }
    case "focusCard": {
      return layout.focusCard(workspace, project(op.pick));
    }
    case "zoomCard": {
      return layout.zoomCard(workspace, project(op.pick));
    }
    case "openTab": {
      const owner = at(projects, op.pick);
      const id = ids.next();
      const binding: layout.Binding = op.claude
        ? { kind: "claude", sessionId: undefined, model: undefined, effort: undefined, permissionMode: undefined, running: false }
        : { kind: "shell", command: undefined };
      const target = op.beside === undefined || owner === undefined ? undefined : at(owner.tabs, op.beside)?.id;
      return layout.openTab(
        workspace,
        owner?.id ?? "missing",
        { id, name: id, customName: undefined, binding },
        target === undefined ? { kind: "alone" } : { kind: "beside", target, edge: op.edge },
        ids.next(),
      );
    }
    case "closeTab": {
      return layout.closeTab(workspace, tab(op.pick));
    }
    case "focusTab": {
      return layout.focusTab(workspace, tab(op.pick));
    }
    case "zoomTab": {
      return layout.zoomTab(workspace, tab(op.pick));
    }
    case "splitInto": {
      return layout.splitInto(workspace, tab(op.pick), tab(op.target), op.edge, ids.next());
    }
    case "unsplit": {
      return layout.unsplit(workspace, tab(op.pick));
    }
    case "resize": {
      return layout.resize(workspace, at(branchIdsOf(workspace), op.pick) ?? "missing", op.ratio);
    }
    case "reorderTabs": {
      const owner = at(projects, op.pick);
      return layout.reorderTabs(workspace, owner?.id ?? "missing", permute(owner?.tabs.map((each) => each.id) ?? [], op.keys));
    }
    case "renameTab": {
      return layout.renameTab(workspace, tab(op.pick), op.name);
    }
    case "setSidebar": {
      return layout.setSidebar(workspace, { width: op.width, collapsed: op.collapsed });
    }
    case "foldProject": {
      return layout.foldProject(workspace, project(op.pick), op.folding);
    }
  }
};

export const run = (ops: readonly Op[]): layout.Workspace => {
  const ids = counter("id");
  return ops.reduce((workspace, op) => {
    const change = step(workspace, op, ids);
    return change.ok ? change.workspace : workspace;
  }, layout.emptyWorkspace);
};

export const opsArbitrary = fc.array(opArbitrary, { minLength: 20, maxLength: 120 });
