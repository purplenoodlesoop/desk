/* A tab of another machine shown in this deskd's window, so one split can
   hold tabs from several machines. The window names it "@machine/project/tab";
   this deskd keeps the name in the layout and nothing else about it: the tab
   itself, its session and its attention stay with the machine that has it.
   Ids deskd makes are UUIDs, which never start with "@" or hold "/". */
export type RemoteTab = {
  readonly machine: string;
  readonly project: string;
  readonly tab: string;
};

export const remoteTab = (leaf: string): RemoteTab | undefined => {
  if (!leaf.startsWith("@")) {
    return undefined;
  }
  const tabAt = leaf.lastIndexOf("/");
  const projectAt = leaf.lastIndexOf("/", tabAt - 1);
  if (projectAt <= 1) {
    return undefined;
  }
  const machine = leaf.slice(1, projectAt);
  const project = leaf.slice(projectAt + 1, tabAt);
  const tab = leaf.slice(tabAt + 1);
  return project === "" || tab === "" ? undefined : { machine, project, tab };
};

export const isRemote = (leaf: string): boolean => remoteTab(leaf) !== undefined;

export const remoteLeaf = ({ machine, project, tab }: RemoteTab): string => `@${machine}/${project}/${tab}`;
