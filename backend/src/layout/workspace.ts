import {
  branchIds,
  clampRatio,
  contains,
  insertBeside,
  leaf,
  leaves,
  neighbour,
  prune,
  remove,
  replaceLeaf,
  resize as resizeTree,
  type Edge,
  type Tree,
} from "./tree.ts";
import { isRemote, remoteTab } from "./remote.ts";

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
  /* What the agent was started with, where it takes them: its effort, and
     "bypassPermissions" for a tab whose tools run unasked. */
  readonly effort: string | undefined;
  readonly permissionMode: string | undefined;
  readonly running: boolean;
};

export type Binding = ClaudeBinding | ShellBinding | AgentBinding;

export type Labels = Readonly<Record<string, string>>;

export type Tab = {
  readonly id: string;
  readonly name: string;
  readonly customName: string | undefined;
  readonly binding: Binding;
  /* What a program that opened the tab labelled it with, the instructions
     appended to Claude's system prompt, and a working folder other than the
     project's (see the spec's Labeled sessions). */
  readonly labels?: Labels;
  readonly instructions?: string;
  readonly cwd?: string;
};

/* A project is a folder and its tabs. Which tabs are on screen, and how,
   is the window's: one split tree of tabs from any project. focusedTab is
   the project's last focused tab, where a jump to the project lands. */
export type Project = {
  readonly id: string;
  readonly folder: string;
  readonly name: string;
  readonly tabs: readonly Tab[];
  readonly focusedTab: string | undefined;
  readonly folding: Folding;
};

export type Folding = "auto" | "open" | "closed";

/* The sidebar: its width, whether it is unpinned, and the machines whose
   projects it folds away. */
export type Sidebar = {
  readonly width: number | undefined;
  readonly collapsed: boolean;
  readonly foldedMachines: readonly string[];
};

/* The screen: a split tree whose leaves are tab ids, the focused tab, and
   the tab zoomed over the rest, if any. A leaf may name a tab of another
   machine (see remote.ts). */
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
  | { readonly kind: "beside"; readonly target: string; readonly edge: Edge }
  | { readonly kind: "offscreen" };

export const emptyWorkspace: Workspace = {
  projects: [],
  window: { root: undefined, focused: undefined, zoomed: undefined },
  sidebar: { width: undefined, collapsed: false, foldedMachines: [] },
};

export const sidebarWidths = { min: 160, max: 480 } as const;

const notFound = (what: string): Change => ({ ok: false, refusal: { kind: "notFound", what } });

const invalid = (reason: string): Change => ({ ok: false, refusal: { kind: "invalid", reason } });

export const findProject = (workspace: Workspace, projectId: string): Project | undefined =>
  workspace.projects.find((project) => project.id === projectId);

export const projectOfTab = (workspace: Workspace, tabId: string): Project | undefined =>
  workspace.projects.find((project) => project.tabs.some((tab) => tab.id === tabId));

export const findTab = (workspace: Workspace, tabId: string): Tab | undefined =>
  projectOfTab(workspace, tabId)?.tabs.find((tab) => tab.id === tabId);

export const allTabs = (workspace: Workspace): readonly Tab[] =>
  workspace.projects.flatMap((project) => project.tabs);

/* A tab the window may show: one of this machine's, or another machine's
   named by a remote leaf. */
const showable = (workspace: Workspace, tabId: string): boolean => findTab(workspace, tabId) !== undefined || isRemote(tabId);

/* What a tab belongs to when the window decides whether it takes the focused
   tab's place: its project, which for another machine's tab is that
   machine's project. */
const groupOf = (workspace: Workspace, tabId: string): string | undefined => {
  const remote = remoteTab(tabId);
  return remote === undefined ? projectOfTab(workspace, tabId)?.id : `@${remote.machine}/${remote.project}`;
};

/** The tabs on screen, in the window tree's order. */
export const shownTabs = (workspace: Workspace): readonly string[] =>
  workspace.window.root === undefined ? [] : leaves(workspace.window.root);

/** The projects with a tab on screen, in the order their first tab shows. */
export const shownProjects = (workspace: Workspace): readonly string[] => [
  ...new Set(shownTabs(workspace).flatMap((tabId) => projectOfTab(workspace, tabId)?.id ?? [])),
];

const onScreen = (workspace: Workspace, tabId: string): boolean => shownTabs(workspace).includes(tabId);

/* Every tab on screen exists and shows once; the focus is on screen whenever
   anything is; the zoomed tab is on screen; each project's last focused tab
   is one of its tabs. */
const normalize = (workspace: Workspace): Workspace => {
  const remote = workspace.window.root === undefined ? [] : leaves(workspace.window.root).filter(isRemote);
  const known = new Set([...allTabs(workspace).map((tab) => tab.id), ...remote]);
  const root = workspace.window.root === undefined ? undefined : prune(workspace.window.root, known);
  const shown = root === undefined ? [] : leaves(root);
  const focused =
    workspace.window.focused !== undefined && shown.includes(workspace.window.focused) ? workspace.window.focused : shown[0];
  const zoomed = workspace.window.zoomed !== undefined && shown.includes(workspace.window.zoomed) ? workspace.window.zoomed : undefined;
  return {
    ...workspace,
    projects: workspace.projects.map((project) =>
      project.focusedTab !== undefined && project.tabs.some((tab) => tab.id === project.focusedTab)
        ? project
        : { ...project, focusedTab: project.tabs.find((tab) => shown.includes(tab.id))?.id ?? project.tabs[0]?.id },
    ),
    window: { root, focused, zoomed },
  };
};

const done = (workspace: Workspace): Change => ({ ok: true, workspace: normalize(workspace) });

const withProject = (workspace: Workspace, project: Project): Workspace => ({
  ...workspace,
  projects: workspace.projects.map((each) => (each.id === project.id ? project : each)),
});

const isPermutation = (ids: readonly string[], of: readonly string[]): boolean =>
  ids.length === of.length && new Set(ids).size === ids.length && of.every((id) => ids.includes(id));

const reorderBy = <T extends { readonly id: string }>(items: readonly T[], ids: readonly string[]): readonly T[] =>
  ids.flatMap((id) => items.filter((item) => item.id === id));

/* The window's focus moves to an on-screen tab, which becomes its project's
   last focused tab too. */
const focusOn = (workspace: Workspace, tabId: string): Workspace => {
  const project = projectOfTab(workspace, tabId);
  const moved = { ...workspace, window: { ...workspace.window, focused: tabId } };
  return project === undefined ? moved : withProject(moved, { ...project, focusedTab: tabId });
};

/* Tabs off the screen: out of the tree, the focus going to a neighbour of
   the focused tab when it leaves, the zoom ending when its tab leaves. */
const takeOff = (workspace: Workspace, tabIds: readonly string[]): Workspace => {
  let { root, focused } = workspace.window;
  for (const tabId of tabIds) {
    if (root === undefined || !contains(root, tabId)) {
      continue;
    }
    if (focused === tabId) {
      focused = neighbour(root, tabId);
    }
    root = remove(root, tabId);
  }
  const left = root === undefined ? [] : leaves(root);
  const nextFocus = focused !== undefined && left.includes(focused) ? focused : left[0];
  const zoomed = workspace.window.zoomed !== undefined && left.includes(workspace.window.zoomed) ? workspace.window.zoomed : undefined;
  const taken = { ...workspace, window: { root, focused: nextFocus, zoomed } };
  return nextFocus === undefined ? taken : focusOn(taken, nextFocus);
};

/* A tab comes on screen: a tab of the focused tab's project takes the
   focused tab's place (the way switching tabs works), a tab of another
   project opens to the right of the focused tab. On an empty screen it fills
   it. Either way it is focused. */
const reveal = (workspace: Workspace, tabId: string, branchId: string): Workspace => {
  if (onScreen(workspace, tabId)) {
    return focusOn(workspace, tabId);
  }
  const { root, focused, zoomed } = workspace.window;
  if (root === undefined || focused === undefined) {
    return focusOn({ ...workspace, window: { root: leaf(tabId), focused: tabId, zoomed: undefined } }, tabId);
  }
  const sameProject = groupOf(workspace, focused) === groupOf(workspace, tabId);
  const window = sameProject
    ? { root: replaceLeaf(root, focused, tabId), focused: tabId, zoomed: zoomed === focused ? tabId : zoomed }
    : { root: insertBeside(root, focused, tabId, "right", branchId), focused: tabId, zoomed: undefined };
  return focusOn({ ...workspace, window }, tabId);
};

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

/** Focuses the project: its last focused tab on screen, any of its tabs on
 screen, or its last focused tab brought on screen. A project without tabs
 has nothing to show. */
export const showProject = (workspace: Workspace, projectId: string, branchId: string): Change => {
  const project = findProject(workspace, projectId);
  if (project === undefined) {
    return notFound("project");
  }
  const shown = project.tabs.map((tab) => tab.id).filter((tabId) => onScreen(workspace, tabId));
  const target =
    project.focusedTab !== undefined && shown.includes(project.focusedTab)
      ? project.focusedTab
      : (shown[0] ?? project.focusedTab ?? project.tabs[0]?.id);
  return target === undefined ? done(workspace) : done(reveal(workspace, target, branchId));
};

/** Takes every tab of the project off the screen; their sessions go on. */
export const hideProject = (workspace: Workspace, projectId: string): Change => {
  const project = findProject(workspace, projectId);
  if (project === undefined) {
    return notFound("project");
  }
  return done(
    takeOff(
      workspace,
      project.tabs.map((tab) => tab.id),
    ),
  );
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
          foldedMachines: [...new Set(sidebar.foldedMachines.filter((machine) => machine !== ""))],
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
): Change =>
  done({
    ...workspace,
    projects: [...workspace.projects, { ...project, tabs: [], focusedTab: undefined, folding: "auto" }],
  });

export const resize = (workspace: Workspace, branchId: string, ratio: number): Change => {
  const { root } = workspace.window;
  if (root === undefined || !branchIds(root).includes(branchId)) {
    return notFound("divider");
  }
  return done({ ...workspace, window: { ...workspace.window, root: resizeTree(root, branchId, clampRatio(ratio)) } });
};

export const removeProject = (workspace: Workspace, projectId: string): Change => {
  const project = findProject(workspace, projectId);
  if (project === undefined) {
    return notFound("project");
  }
  const hidden = takeOff(
    workspace,
    project.tabs.map((tab) => tab.id),
  );
  return done({ ...hidden, projects: hidden.projects.filter((each) => each.id !== projectId) });
};

/** A new tab, focused: alone it comes on screen as any revealed tab does,
 beside a tab on screen it splits that tab. */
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
  const appended = withProject(workspace, { ...project, tabs: [...project.tabs, tab] });
  switch (placement.kind) {
    case "offscreen": {
      return done(appended);
    }
    case "alone": {
      return done(reveal(appended, tab.id, branchId));
    }
    case "beside": {
      if (!showable(workspace, placement.target)) {
        return notFound("tab to split beside");
      }
      const { root } = appended.window;
      if (root === undefined || !contains(root, placement.target)) {
        return done(reveal(appended, tab.id, branchId));
      }
      return done(
        focusOn(
          {
            ...appended,
            window: { root: insertBeside(root, placement.target, tab.id, placement.edge, branchId), focused: tab.id, zoomed: undefined },
          },
          tab.id,
        ),
      );
    }
  }
};

export const closeTab = (workspace: Workspace, tabId: string): Change => {
  const project = projectOfTab(workspace, tabId);
  if (project === undefined) {
    return notFound("tab");
  }
  const index = project.tabs.findIndex((tab) => tab.id === tabId);
  const remaining = project.tabs.filter((tab) => tab.id !== tabId);
  const stripNeighbour = (remaining[index] ?? remaining[index - 1])?.id;
  const off = takeOff(workspace, [tabId]);
  const after = findProject(off, project.id) ?? project;
  return done(
    withProject(off, {
      ...after,
      tabs: remaining,
      focusedTab: after.focusedTab === tabId ? stripNeighbour : after.focusedTab,
    }),
  );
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

/** Sets labels: a key with an empty value is removed; with none left the tab has none. */
export const setLabels = (workspace: Workspace, tabId: string, labels: Labels): Change =>
  updateTab(workspace, tabId, (tab) => {
    const merged = Object.fromEntries(
      Object.entries({ ...tab.labels, ...labels }).filter(([, value]) => value !== ""),
    );
    const { labels: _old, ...rest } = tab;
    return Object.keys(merged).length === 0 ? rest : { ...rest, labels: merged };
  });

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

/** Focuses the tab, bringing it on screen first if it is not. */
export const focusTab = (workspace: Workspace, tabId: string, branchId: string): Change =>
  showable(workspace, tabId) ? done(reveal(workspace, tabId, branchId)) : notFound("tab");

/** The tab fills the window; again, and the split comes back. */
export const zoomTab = (workspace: Workspace, tabId: string, branchId: string): Change => {
  if (!showable(workspace, tabId)) {
    return notFound("tab");
  }
  const zoomed = workspace.window.zoomed === tabId;
  const shown = reveal(workspace, tabId, branchId);
  return done({ ...shown, window: { ...shown.window, zoomed: zoomed ? undefined : tabId } });
};

/** Takes the tab off the screen and keeps it: its session goes on and it
 stays in the sidebar. */
export const hideTab = (workspace: Workspace, tabId: string): Change => {
  if (!showable(workspace, tabId)) {
    return notFound("tab");
  }
  return onScreen(workspace, tabId) ? done(takeOff(workspace, [tabId])) : invalid("The tab is not on screen");
};

/** Moves the tab beside another, from any project, bringing that one on
 screen first if it is not. */
export const splitInto = (
  workspace: Workspace,
  tabId: string,
  target: string,
  edge: Edge,
  branchId: string,
): Change => {
  if (!showable(workspace, tabId)) {
    return notFound("tab");
  }
  if (tabId === target) {
    return invalid("A tab cannot be split beside itself");
  }
  if (!showable(workspace, target)) {
    return notFound("tab to split beside");
  }
  const shown = onScreen(workspace, target) ? workspace : reveal(takeOff(workspace, [tabId]), target, `${branchId}:shown`);
  const rest = shown.window.root === undefined ? undefined : remove(shown.window.root, tabId);
  if (rest === undefined) {
    return done(focusOn({ ...shown, window: { root: leaf(tabId), focused: tabId, zoomed: undefined } }, tabId));
  }
  return done(
    focusOn({ ...shown, window: { root: insertBeside(rest, target, tabId, edge, branchId), focused: tabId, zoomed: undefined } }, tabId),
  );
};

/** Takes the tab out of the split, off the screen; nothing when it is not on it. */
export const unsplit = (workspace: Workspace, tabId: string): Change =>
  showable(workspace, tabId) ? done(takeOff(workspace, [tabId])) : notFound("tab");

/* The shape stored before the window held tabs: the window split projects,
   and each project showed the split of its own tabs that held its focused
   tab (or that tab alone). */
export type LegacyProject = Project & {
  readonly splits: readonly Tree[];
  readonly zoomedTab: string | undefined;
};

export type Legacy = {
  readonly projects: readonly LegacyProject[];
  readonly root: Tree | undefined;
  readonly focusedProject: string | undefined;
  readonly zoomedProject: string | undefined;
  readonly sidebar: Sidebar;
};

const shownGroup = (project: LegacyProject): Tree | undefined => {
  const focused = project.focusedTab;
  if (focused === undefined) {
    return undefined;
  }
  return project.splits.find((tree) => contains(tree, focused)) ?? leaf(focused);
};

const substitute = (tree: Tree, groups: ReadonlyMap<string, Tree | undefined>): Tree | undefined => {
  if (tree.kind === "leaf") {
    return groups.get(tree.leaf);
  }
  const first = substitute(tree.first, groups);
  const second = substitute(tree.second, groups);
  if (first === undefined) {
    return second;
  }
  if (second === undefined) {
    return first;
  }
  return { ...tree, first, second };
};

/** The old shape in the new one, the screen kept as it was: each project in
 the window replaced by the tabs it showed, the focus on the focused project's
 tab, and a zoomed project's zoomed tab still zoomed. */
export const fromLegacy = (legacy: Legacy): Workspace => {
  const groups = new Map(legacy.projects.map((project) => [project.id, shownGroup(project)] as const));
  const focusedProject = legacy.projects.find((project) => project.id === legacy.focusedProject);
  const zoomedProject = legacy.projects.find((project) => project.id === legacy.zoomedProject);
  return normalize({
    projects: legacy.projects.map(({ splits: _splits, zoomedTab: _zoomed, ...project }) => project),
    window: {
      root: legacy.root === undefined ? undefined : substitute(legacy.root, groups),
      focused: focusedProject?.focusedTab,
      zoomed: zoomedProject?.zoomedTab,
    },
    sidebar: legacy.sidebar,
  });
};
