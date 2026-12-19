import {
  beside,
  branchIds,
  clampRatio,
  contains,
  insertBeside,
  leaf,
  leaves,
  neighbour,
  remove,
  replaceLeaf,
  resize as resizeTree,
  type Edge,
  type Tree,
} from "./tree.ts";

export type ClaudeBinding = {
  readonly kind: "claude";
  readonly sessionId: string | undefined;
  readonly model: string | undefined;
  readonly effort: string | undefined;
  readonly permissionMode: string | undefined;
  readonly running: boolean;
};

export type ShellBinding = {
  readonly kind: "shell";
  readonly command: string | undefined;
};

export type AgentBinding = {
  readonly kind: "agent";
  readonly agentId: string;
  readonly sessionId: string | undefined;
  readonly model: string | undefined;
  readonly running: boolean;
};

export type Binding = ClaudeBinding | ShellBinding | AgentBinding;

export type Tab = {
  readonly id: string;
  readonly name: string;
  readonly customName: string | undefined;
  readonly binding: Binding;
};

export type Project = {
  readonly id: string;
  readonly folder: string;
  readonly name: string;
  readonly tabs: readonly Tab[];
  readonly splits: readonly Tree[];
  readonly focusedTab: string | undefined;
  readonly zoomedTab: string | undefined;
  readonly folding: Folding;
};

export type Folding = "auto" | "open" | "closed";

export type Sidebar = {
  readonly width: number | undefined;
  readonly collapsed: boolean;
};

export type WindowLayout = {
  readonly root: Tree | undefined;
  readonly focused: string | undefined;
  readonly zoomed: string | undefined;
};

export type Workspace = {
  readonly projects: readonly Project[];
  readonly window: WindowLayout;
  readonly sidebar: Sidebar;
};

export type Refusal =
  | { readonly kind: "notFound"; readonly what: string }
  | { readonly kind: "invalid"; readonly reason: string };

export type Change =
  | { readonly ok: true; readonly workspace: Workspace }
  | { readonly ok: false; readonly refusal: Refusal };

export type Placement =
  | { readonly kind: "alone" }
  | { readonly kind: "beside"; readonly target: string; readonly edge: Edge };

export const emptyWorkspace: Workspace = {
  projects: [],
  window: { root: undefined, focused: undefined, zoomed: undefined },
  sidebar: { width: undefined, collapsed: false },
};

export const sidebarWidths = { min: 160, max: 480 } as const;

const notFound = (what: string): Change => ({ ok: false, refusal: { kind: "notFound", what } });

const invalid = (reason: string): Change => ({ ok: false, refusal: { kind: "invalid", reason } });

const shownGroupOf = (project: Project): readonly string[] => {
  const focused = project.focusedTab;
  if (focused === undefined) {
    return [];
  }
  const split = project.splits.find((tree) => contains(tree, focused));
  return split === undefined ? [focused] : leaves(split);
};

export const shownTabs = shownGroupOf;

const normalize = (workspace: Workspace): Workspace => {
  const shownProjects = workspace.window.root === undefined ? [] : leaves(workspace.window.root);
  return {
    ...workspace,
    projects: workspace.projects.map((project) =>
      project.zoomedTab !== undefined && !shownGroupOf(project).includes(project.zoomedTab)
        ? { ...project, zoomedTab: undefined }
        : project,
    ),
    window:
      workspace.window.zoomed !== undefined && !shownProjects.includes(workspace.window.zoomed)
        ? { ...workspace.window, zoomed: undefined }
        : workspace.window,
  };
};

const done = (workspace: Workspace): Change => ({ ok: true, workspace: normalize(workspace) });

export const findProject = (workspace: Workspace, projectId: string): Project | undefined =>
  workspace.projects.find((project) => project.id === projectId);

export const projectOfTab = (workspace: Workspace, tabId: string): Project | undefined =>
  workspace.projects.find((project) => project.tabs.some((tab) => tab.id === tabId));

export const findTab = (workspace: Workspace, tabId: string): Tab | undefined =>
  projectOfTab(workspace, tabId)?.tabs.find((tab) => tab.id === tabId);

export const allTabs = (workspace: Workspace): readonly Tab[] =>
  workspace.projects.flatMap((project) => project.tabs);

const withProject = (workspace: Workspace, project: Project): Workspace => ({
  ...workspace,
  projects: workspace.projects.map((each) => (each.id === project.id ? project : each)),
});

const isPermutation = (ids: readonly string[], of: readonly string[]): boolean =>
  ids.length === of.length && new Set(ids).size === ids.length && of.every((id) => ids.includes(id));

const reorderBy = <T extends { readonly id: string }>(items: readonly T[], ids: readonly string[]): readonly T[] =>
  ids.flatMap((id) => items.filter((item) => item.id === id));

export const shownProjects = (workspace: Workspace): readonly string[] =>
  workspace.window.root === undefined ? [] : leaves(workspace.window.root);

export const renameProject = (workspace: Workspace, projectId: string, name: string): Change => {
  const project = findProject(workspace, projectId);
  if (project === undefined) {
    return notFound("project");
  }
  return done(withProject(workspace, { ...project, name: name === "" ? project.name : name }));
};

export const reorderProjects = (workspace: Workspace, ids: readonly string[]): Change =>
  isPermutation(
    ids,
    workspace.projects.map((project) => project.id),
  )
    ? done({ ...workspace, projects: reorderBy(workspace.projects, ids) })
    : invalid("The order must name every project exactly once");

export const showProject = (workspace: Workspace, projectId: string): Change => {
  if (findProject(workspace, projectId) === undefined) {
    return notFound("project");
  }
  const { root, focused, zoomed } = workspace.window;
  if (root !== undefined && contains(root, projectId)) {
    return done({ ...workspace, window: { ...workspace.window, focused: projectId } });
  }
  if (root === undefined || focused === undefined) {
    return done({
      ...workspace,
      window: { root: leaf(projectId), focused: projectId, zoomed: undefined },
    });
  }
  return done({
    ...workspace,
    window: {
      root: replaceLeaf(root, focused, projectId),
      focused: projectId,
      zoomed: zoomed === focused ? projectId : zoomed,
    },
  });
};

export const setSidebar = (workspace: Workspace, sidebar: Sidebar): Change =>
  sidebar.width !== undefined && !Number.isFinite(sidebar.width)
    ? invalid("The sidebar width must be a number")
    : done({
        ...workspace,
        sidebar: {
          width:
            sidebar.width === undefined
              ? undefined
              : Math.min(sidebarWidths.max, Math.max(sidebarWidths.min, sidebar.width)),
          collapsed: sidebar.collapsed,
        },
      });

export const foldProject = (workspace: Workspace, projectId: string, folding: Folding): Change =>
  findProject(workspace, projectId) === undefined
    ? notFound("project")
    : done({
        ...workspace,
        projects: workspace.projects.map((project) => (project.id === projectId ? { ...project, folding } : project)),
      });

export const addProject = (
  workspace: Workspace,
  project: { readonly id: string; readonly folder: string; readonly name: string },
): Change => {
  const added: Workspace = {
    ...workspace,
    projects: [
      ...workspace.projects,
      { ...project, tabs: [], splits: [], focusedTab: undefined, zoomedTab: undefined, folding: "auto" },
    ],
  };
  return workspace.window.root === undefined ? showProject(added, project.id) : done(added);
};

export type CardTarget = { readonly project: string | undefined; readonly beside: string | undefined };

export const openCard = (
  workspace: Workspace,
  edge: Edge,
  branchId: string,
  target: CardTarget,
): Change => {
  const shown = shownProjects(workspace);
  const next =
    target.project === undefined
      ? workspace.projects.find((project) => !shown.includes(project.id))
      : workspace.projects.find((project) => project.id === target.project);
  if (next === undefined) {
    return invalid(target.project === undefined ? "Every project is already shown" : "No such project");
  }
  const { root, focused } = workspace.window;
  const anchor = target.beside ?? focused;
  if (anchor === next.id) {
    return shown.includes(next.id)
      ? done({ ...workspace, window: { ...workspace.window, focused: next.id } })
      : showProject(workspace, next.id);
  }
  const rest = root === undefined ? undefined : remove(root, next.id);
  if (rest === undefined || anchor === undefined || !contains(rest, anchor)) {
    return showProject(workspace, next.id);
  }
  return done({
    ...workspace,
    window: { root: insertBeside(rest, anchor, next.id, edge, branchId), focused: next.id, zoomed: undefined },
  });
};

export const closeCard = (workspace: Workspace, projectId: string): Change => {
  const { root, focused, zoomed } = workspace.window;
  if (root === undefined || !contains(root, projectId)) {
    return notFound("card");
  }
  const rest = remove(root, projectId);
  const nextFocus =
    focused === projectId ? (neighbour(root, projectId) ?? (rest === undefined ? undefined : leaves(rest)[0])) : focused;
  return done({
    ...workspace,
    window: { root: rest, focused: rest === undefined ? undefined : nextFocus, zoomed: zoomed === projectId ? undefined : zoomed },
  });
};

export const focusCard = (workspace: Workspace, projectId: string): Change =>
  shownProjects(workspace).includes(projectId)
    ? done({ ...workspace, window: { ...workspace.window, focused: projectId } })
    : notFound("card");

export const zoomCard = (workspace: Workspace, projectId: string): Change =>
  shownProjects(workspace).includes(projectId)
    ? done({
        ...workspace,
        window: {
          ...workspace.window,
          focused: projectId,
          zoomed: workspace.window.zoomed === projectId ? undefined : projectId,
        },
      })
    : notFound("card");

export const resize = (workspace: Workspace, branchId: string, ratio: number): Change => {
  const inWindow = workspace.window.root !== undefined && branchIds(workspace.window.root).includes(branchId);
  const inProjects = workspace.projects.some((project) =>
    project.splits.some((tree) => branchIds(tree).includes(branchId)),
  );
  if (!inWindow && !inProjects) {
    return notFound("divider");
  }
  return done({
    ...workspace,
    projects: workspace.projects.map((project) => ({
      ...project,
      splits: project.splits.map((tree) => resizeTree(tree, branchId, clampRatio(ratio))),
    })),
    window: {
      ...workspace.window,
      root: workspace.window.root === undefined ? undefined : resizeTree(workspace.window.root, branchId, clampRatio(ratio)),
    },
  });
};

export const removeProject = (workspace: Workspace, projectId: string): Change => {
  if (findProject(workspace, projectId) === undefined) {
    return notFound("project");
  }
  const hidden = shownProjects(workspace).includes(projectId) ? closeCard(workspace, projectId) : done(workspace);
  if (!hidden.ok) {
    return hidden;
  }
  return done({
    ...hidden.workspace,
    projects: hidden.workspace.projects.filter((project) => project.id !== projectId),
  });
};

const detach = (project: Project, tabId: string): Project => ({
  ...project,
  splits: project.splits.flatMap((tree) => {
    const rest = remove(tree, tabId);
    return rest === undefined || rest.kind === "leaf" ? [] : [rest];
  }),
});

const placeBeside = (project: Project, tabId: string, target: string, edge: Edge, branchId: string): Project => {
  const existing = project.splits.find((tree) => contains(tree, target));
  return {
    ...project,
    splits:
      existing === undefined
        ? [...project.splits, beside(leaf(target), tabId, edge, branchId)]
        : project.splits.map((tree) => (tree === existing ? insertBeside(tree, target, tabId, edge, branchId) : tree)),
  };
};

const focusIn = (workspace: Workspace, project: Project, tabId: string): Change =>
  showProject(withProject(workspace, { ...project, focusedTab: tabId }), project.id);

export const openTab = (
  workspace: Workspace,
  projectId: string,
  tab: Tab,
  placement: Placement,
  branchId: string,
): Change => {
  const project = findProject(workspace, projectId);
  if (project === undefined) {
    return notFound("project");
  }
  const appended: Project = { ...project, tabs: [...project.tabs, tab] };
  switch (placement.kind) {
    case "alone": {
      return focusIn(workspace, appended, tab.id);
    }
    case "beside": {
      if (!project.tabs.some((each) => each.id === placement.target)) {
        return notFound("tab to split beside");
      }
      return focusIn(workspace, placeBeside(appended, tab.id, placement.target, placement.edge, branchId), tab.id);
    }
  }
};

export const closeTab = (workspace: Workspace, tabId: string): Change => {
  const project = projectOfTab(workspace, tabId);
  if (project === undefined) {
    return notFound("tab");
  }
  const index = project.tabs.findIndex((tab) => tab.id === tabId);
  const split = project.splits.find((tree) => contains(tree, tabId));
  const remaining = project.tabs.filter((tab) => tab.id !== tabId);
  const stripNeighbour = (remaining[index] ?? remaining[index - 1])?.id;
  const focusedTab =
    project.focusedTab === tabId
      ? ((split === undefined ? undefined : neighbour(split, tabId)) ?? stripNeighbour)
      : project.focusedTab;
  return done(withProject(workspace, { ...detach(project, tabId), tabs: remaining, focusedTab }));
};

export const updateTab = (workspace: Workspace, tabId: string, update: (tab: Tab) => Tab): Change => {
  const project = projectOfTab(workspace, tabId);
  if (project === undefined) {
    return notFound("tab");
  }
  return done(
    withProject(workspace, {
      ...project,
      tabs: project.tabs.map((tab) => (tab.id === tabId ? { ...update(tab), id: tab.id } : tab)),
    }),
  );
};

export const renameTab = (workspace: Workspace, tabId: string, name: string): Change =>
  updateTab(workspace, tabId, (tab) => ({ ...tab, customName: name === "" ? undefined : name }));

export const reorderTabs = (workspace: Workspace, projectId: string, ids: readonly string[]): Change => {
  const project = findProject(workspace, projectId);
  if (project === undefined) {
    return notFound("project");
  }
  return isPermutation(
    ids,
    project.tabs.map((tab) => tab.id),
  )
    ? done(withProject(workspace, { ...project, tabs: reorderBy(project.tabs, ids) }))
    : invalid("The order must name every tab of the project exactly once");
};

export const focusTab = (workspace: Workspace, tabId: string): Change => {
  const project = projectOfTab(workspace, tabId);
  return project === undefined ? notFound("tab") : focusIn(workspace, project, tabId);
};

/// The tab fills the window: its card zoomed over the other cards and the tab
/// over the rest of its split. Again, and everything comes back. A tab alone
/// in its card zooms with the card, so zooming it always shows.
export const zoomTab = (workspace: Workspace, tabId: string): Change => {
  const project = projectOfTab(workspace, tabId);
  if (project === undefined) {
    return notFound("tab");
  }
  const alone = shownGroupOf({ ...project, focusedTab: tabId }).length <= 1;
  const zoomed = workspace.window.zoomed === project.id && (alone || project.zoomedTab === tabId);
  const focused = focusIn(workspace, { ...project, zoomedTab: zoomed || alone ? undefined : tabId }, tabId);
  return focused.ok
    ? done({
        ...focused.workspace,
        window: { ...focused.workspace.window, focused: project.id, zoomed: zoomed ? undefined : project.id },
      })
    : focused;
};

/// Takes the tab off the screen and keeps it: out of its split, the focus
/// going to the split's neighbour, or, when the tab was all its card showed,
/// the card closed. Its session goes on and it stays in the sidebar.
export const hideTab = (workspace: Workspace, tabId: string): Change => {
  const project = projectOfTab(workspace, tabId);
  if (project === undefined) {
    return notFound("tab");
  }
  const group = shownGroupOf(project);
  if (!shownProjects(workspace).includes(project.id) || !group.includes(tabId)) {
    return invalid("The tab is not on screen");
  }
  if (group.length <= 1) {
    return closeCard(workspace, project.id);
  }
  const split = project.splits.find((tree) => contains(tree, tabId));
  const focusedTab =
    project.focusedTab === tabId && split !== undefined ? (neighbour(split, tabId) ?? project.focusedTab) : project.focusedTab;
  return done(withProject(workspace, { ...detach(project, tabId), focusedTab }));
};

export const splitInto = (
  workspace: Workspace,
  tabId: string,
  target: string,
  edge: Edge,
  branchId: string,
): Change => {
  const project = projectOfTab(workspace, tabId);
  if (project === undefined) {
    return notFound("tab");
  }
  if (tabId === target) {
    return invalid("A tab cannot be split beside itself");
  }
  if (!project.tabs.some((tab) => tab.id === target)) {
    return invalid("Tabs split together must belong to the same project");
  }
  return focusIn(workspace, placeBeside(detach(project, tabId), tabId, target, edge, branchId), tabId);
};

export const unsplit = (workspace: Workspace, tabId: string): Change => {
  const project = projectOfTab(workspace, tabId);
  return project === undefined ? notFound("tab") : done(withProject(workspace, detach(project, tabId)));
};
