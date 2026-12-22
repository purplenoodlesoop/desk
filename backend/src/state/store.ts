import Database from "better-sqlite3";
import { z } from "zod";
import { fromBinary, toBinary } from "@bufbuild/protobuf";
import { asc, eq, isNotNull, notInArray, sql } from "drizzle-orm";
import { drizzle } from "drizzle-orm/better-sqlite3";
import { migrate } from "drizzle-orm/better-sqlite3/migrator";
import { fileURLToPath } from "node:url";
import type { Attachment, Queue } from "../claude/queue.ts";
import { leaves, type Tree } from "../layout/tree.ts";
import { fromLegacy, type Binding, type LegacyProject, type Tab, type Workspace } from "../layout/workspace.ts";
import { ItemSchema, type Item } from "../gen/desk/v1/claude_pb.js";
import type { Spends } from "../status/spend.ts";
import { attachments, conversation, drafts, projects, queued, spend, splitNodes, tabs, windowLayout } from "./schema.ts";

export type Draft = {
  readonly text: string;
  readonly images: readonly Attachment[];
};

export type Stored = {
  readonly workspace: Workspace;
  readonly drafts: ReadonlyMap<string, Draft>;
  readonly queues: ReadonlyMap<string, Queue>;
  readonly spends: Spends;
};

/** Agent tabs' conversations, kept so reading one starts no agent. */
export type Conversations = {
  /** The tabs with one. */
  readonly tabs: () => ReadonlySet<string>;
  readonly read: (tabId: string) => readonly Item[];
  /** Writes items at their places in the tab's conversation, new or changed. */
  readonly write: (tabId: string, items: readonly { readonly position: number; readonly item: Item }[]) => void;
  /** The images they show. */
  readonly images: () => readonly string[];
  readonly keepOnly: (tabIds: readonly string[]) => void;
};

export type Store = {
  readonly conversations: Conversations;
  readonly load: () => Stored;
  readonly save: (stored: Stored) => void;
  readonly close: () => void;
};

type NodeRow = typeof splitNodes.$inferInsert;

const migrationsFolder = fileURLToPath(new URL("../../drizzle", import.meta.url));

const windowOwner = "window";

const nodeRows = (owner: string, tree: Tree, parent: string | null, slot: number): readonly NodeRow[] => {
  switch (tree.kind) {
    case "leaf": {
      return [{ id: `${owner}/${tree.leaf}`, owner, parent, slot, kind: "leaf", leaf: tree.leaf }];
    }
    case "branch": {
      return [
        { id: tree.id, owner, parent, slot, kind: "branch", axis: tree.axis, ratio: tree.ratio },
        ...nodeRows(owner, tree.first, tree.id, 0),
        ...nodeRows(owner, tree.second, tree.id, 1),
      ];
    }
  }
};

type NodeSelect = typeof splitNodes.$inferSelect;

const treeOf = (row: NodeSelect, children: ReadonlyMap<string, readonly NodeSelect[]>): Tree | undefined => {
  if (row.kind === "leaf") {
    return row.leaf === null ? undefined : { kind: "leaf", leaf: row.leaf };
  }
  const below = children.get(row.id) ?? [];
  const firstRow = below.find((child) => child.slot === 0);
  const secondRow = below.find((child) => child.slot === 1);
  const first = firstRow === undefined ? undefined : treeOf(firstRow, children);
  const second = secondRow === undefined ? undefined : treeOf(secondRow, children);
  if (first === undefined || second === undefined || row.axis === null || row.ratio === null) {
    return undefined;
  }
  return { kind: "branch", id: row.id, axis: row.axis, ratio: row.ratio, first, second };
};

const bindingOf = (row: typeof tabs.$inferSelect): Binding => {
  switch (row.kind) {
    case "claude": {
      return {
        kind: "claude",
        sessionId: row.sessionId ?? undefined,
        model: row.model ?? undefined,
        effort: row.effort ?? undefined,
        permissionMode: row.permissionMode ?? undefined,
        running: row.running,
      };
    }
    case "agent": {
      return {
        kind: "agent",
        agentId: row.agent ?? "",
        sessionId: row.sessionId ?? undefined,
        model: row.model ?? undefined,
        effort: row.effort ?? undefined,
        permissionMode: row.permissionMode ?? undefined,
        running: row.running,
      };
    }
    case "shell": {
      return { kind: "shell", command: row.command ?? undefined };
    }
  }
};

const tabRow = (tab: Tab, projectId: string, position: number): typeof tabs.$inferInsert => {
  const common = {
    id: tab.id,
    projectId,
    position,
    name: tab.name,
    customName: tab.customName ?? null,
    labels: tab.labels === undefined ? null : JSON.stringify(tab.labels),
    instructions: tab.instructions ?? null,
    cwd: tab.cwd ?? null,
  };
  switch (tab.binding.kind) {
    case "claude": {
      return {
        ...common,
        kind: "claude",
        sessionId: tab.binding.sessionId ?? null,
        model: tab.binding.model ?? null,
        effort: tab.binding.effort ?? null,
        permissionMode: tab.binding.permissionMode ?? null,
        running: tab.binding.running,
      };
    }
    case "agent": {
      return {
        ...common,
        kind: "agent",
        agent: tab.binding.agentId,
        sessionId: tab.binding.sessionId ?? null,
        model: tab.binding.model ?? null,
        effort: tab.binding.effort ?? null,
        permissionMode: tab.binding.permissionMode ?? null,
        running: tab.binding.running,
      };
    }
    case "shell": {
      return { ...common, kind: "shell", command: tab.binding.command ?? null };
    }
  }
};

const labelsSchema = z.record(z.string(), z.string());

/* A tab's labels, instructions and working folder, each only when it has one. */
const labeledOf = (row: typeof tabs.$inferSelect): Pick<Tab, "labels" | "instructions" | "cwd"> => {
  const parsed = row.labels === null ? undefined : labelsSchema.safeParse(JSON.parse(row.labels));
  return {
    ...(parsed?.success === true ? { labels: parsed.data } : {}),
    ...(row.instructions === null ? {} : { instructions: row.instructions }),
    ...(row.cwd === null ? {} : { cwd: row.cwd }),
  };
};

const namesSchema = z.array(z.string());

const namesOf = (text: string | null | undefined): readonly string[] => {
  const parsed = text === null || text === undefined ? undefined : namesSchema.safeParse(JSON.parse(text));
  return parsed?.success === true ? parsed.data : [];
};

const groupBy = <T>(items: readonly T[], key: (item: T) => string): ReadonlyMap<string, readonly T[]> =>
  Map.groupBy(items, key);

export const openStore = (file: string): Store => {
  const sqlite = new Database(file);
  sqlite.pragma("journal_mode = WAL");
  sqlite.pragma("foreign_keys = ON");
  const db = drizzle({ client: sqlite });
  migrate(db, { migrationsFolder });

  const load = (): Stored => {
    const nodes = db.select().from(splitNodes).all();
    const children = groupBy(
      nodes.filter((node) => node.parent !== null),
      (node) => node.parent ?? "",
    );
    const rootsOf = (owner: string): readonly Tree[] =>
      nodes
        .filter((node) => node.owner === owner && node.parent === null)
        .toSorted((a, b) => a.slot - b.slot)
        .flatMap((node) => {
          const tree = treeOf(node, children);
          return tree === undefined ? [] : [tree];
        });
    const tabRows = groupBy(db.select().from(tabs).orderBy(asc(tabs.position)).all(), (row) => row.projectId);
    const loadedProjects: readonly LegacyProject[] = db
      .select()
      .from(projects)
      .orderBy(asc(projects.position))
      .all()
      .map((row) => ({
        id: row.id,
        folder: row.folder,
        name: row.name,
        tabs: (tabRows.get(row.id) ?? []).map((tab) => ({
          id: tab.id,
          name: tab.name,
          customName: tab.customName ?? undefined,
          binding: bindingOf(tab),
          ...labeledOf(tab),
        })),
        splits: rootsOf(row.id),
        focusedTab: row.focusedTab ?? undefined,
        zoomedTab: row.zoomedTab ?? undefined,
        folding: row.folding,
      }));
    const layout = db.select().from(windowLayout).all().at(0);
    const root = rootsOf(windowOwner).at(0);
    const sidebar = {
      width: layout?.sidebarWidth ?? undefined,
      collapsed: layout?.sidebarCollapsed ?? false,
      foldedMachines: namesOf(layout?.foldedMachines),
    };
    const projectIds = new Set(loadedProjects.map((project) => project.id));
    /* A workspace stored before the window held tabs: its window split
       projects, and projects kept splits of their own. */
    const legacy =
      nodes.some((node) => node.owner !== windowOwner) ||
      (root !== undefined && leaves(root).some((id) => projectIds.has(id))) ||
      (layout !== undefined && layout.focusedTab === null && layout.focusedProject !== null);
    const workspace: Workspace = legacy
      ? fromLegacy({
          projects: loadedProjects,
          root,
          focusedProject: layout?.focusedProject ?? undefined,
          zoomedProject: layout?.zoomedProject ?? undefined,
          sidebar,
        })
      : {
          projects: loadedProjects.map(({ splits: _splits, zoomedTab: _zoomed, ...project }) => project),
          window: { root, focused: layout?.focusedTab ?? undefined, zoomed: layout?.zoomedTab ?? undefined },
          sidebar,
        };
    const images = groupBy(
      db.select().from(attachments).orderBy(asc(attachments.position)).all(),
      (row) => row.owner,
    );
    const imagesOf = (owner: string): readonly Attachment[] =>
      (images.get(owner) ?? []).map((row) => ({ mediaType: row.mediaType, file: row.file }));
    const queuedRows = groupBy(db.select().from(queued).orderBy(asc(queued.position)).all(), (row) => row.tabId);
    return {
      workspace,
      drafts: new Map(
        db
          .select()
          .from(drafts)
          .all()
          .map((row) => [row.tabId, { text: row.text, images: imagesOf(row.tabId) }]),
      ),
      queues: new Map(
        [...queuedRows].map(([tabId, rows]) => [
          tabId,
          rows.map((row) => ({ id: row.id, text: row.text, images: imagesOf(row.id) })),
        ]),
      ),
      spends: new Map(
        db
          .select()
          .from(spend)
          .all()
          .map((row) => [row.owner, { week: row.week, spent: row.spent, seen: row.seen ?? undefined }]),
      ),
    };
  };

  const save = (stored: Stored): void => {
    const { workspace } = stored;
    const draftEntries = [...stored.drafts].filter(([, draft]) => draft.text !== "" || draft.images.length > 0);
    const queueEntries = [...stored.queues].filter(([, queue]) => queue.length > 0);
    const projectRows = workspace.projects.map((project, position) => ({
      id: project.id,
      folder: project.folder,
      name: project.name,
      position,
      focusedTab: project.focusedTab ?? null,
      zoomedTab: null,
      folding: project.folding,
    }));
    const tabRows = workspace.projects.flatMap((project) =>
      project.tabs.map((tab, position) => tabRow(tab, project.id, position)),
    );
    const treeRows = workspace.window.root === undefined ? [] : nodeRows(windowOwner, workspace.window.root, null, 0);
    const attachmentRows = [
      ...draftEntries.flatMap(([tabId, draft]) =>
        draft.images.map((image, position) => ({ owner: tabId, position, ...image })),
      ),
      ...queueEntries.flatMap(([, queue]) =>
        queue.flatMap((message) => message.images.map((image, position) => ({ owner: message.id, position, ...image }))),
      ),
    ];
    const queuedRows = queueEntries.flatMap(([tabId, queue]) =>
      queue.map((message, position) => ({ id: message.id, tabId, position, text: message.text })),
    );
    const spendRows = [...stored.spends].map(([owner, each]) => ({ owner, week: each.week, spent: each.spent, seen: each.seen ?? null }));
    db.transaction((tx) => {
      tx.delete(spend).run();
      if (spendRows.length > 0) {
        tx.insert(spend).values(spendRows).run();
      }
      tx.delete(attachments).run();
      tx.delete(queued).run();
      tx.delete(drafts).run();
      tx.delete(splitNodes).run();
      tx.delete(tabs).run();
      tx.delete(projects).run();
      tx.delete(windowLayout).run();
      if (projectRows.length > 0) {
        tx.insert(projects).values(projectRows).run();
      }
      if (tabRows.length > 0) {
        tx.insert(tabs).values(tabRows).run();
      }
      if (treeRows.length > 0) {
        tx.insert(splitNodes).values([...treeRows]).run();
      }
      tx.insert(windowLayout)
        .values({
          id: 1,
          focusedProject: null,
          zoomedProject: null,
          focusedTab: workspace.window.focused ?? null,
          zoomedTab: workspace.window.zoomed ?? null,
          sidebarWidth: workspace.sidebar.width ?? null,
          sidebarCollapsed: workspace.sidebar.collapsed,
          foldedMachines: workspace.sidebar.foldedMachines.length === 0 ? null : JSON.stringify(workspace.sidebar.foldedMachines),
        })
        .run();
      if (draftEntries.length > 0) {
        tx.insert(drafts)
          .values(draftEntries.map(([tabId, draft]) => ({ tabId, text: draft.text })))
          .run();
      }
      if (queuedRows.length > 0) {
        tx.insert(queued).values(queuedRows).run();
      }
      if (attachmentRows.length > 0) {
        tx.insert(attachments).values(attachmentRows).run();
      }
    });
  };

  const conversations: Conversations = {
    tabs: () => new Set(db.selectDistinct({ tabId: conversation.tabId }).from(conversation).all().map((row) => row.tabId)),
    read: (tabId) =>
      db
        .select()
        .from(conversation)
        .where(eq(conversation.tabId, tabId))
        .orderBy(asc(conversation.position))
        .all()
        .map((row) => fromBinary(ItemSchema, row.item)),
    write: (tabId, items) => {
      db.transaction((tx) => {
        for (const { position, item } of items) {
          tx.insert(conversation)
            .values({
              tabId,
              itemId: item.id,
              position,
              item: Buffer.from(toBinary(ItemSchema, item)),
              images: item.userImageKeys.length === 0 ? null : JSON.stringify(item.userImageKeys),
            })
            .onConflictDoUpdate({
              target: [conversation.tabId, conversation.itemId],
              set: { position: sql`excluded.position`, item: sql`excluded.item`, images: sql`excluded.images` },
            })
            .run();
        }
      });
    },
    images: () =>
      db
        .select({ images: conversation.images })
        .from(conversation)
        .where(isNotNull(conversation.images))
        .all()
        .flatMap((row) => namesOf(row.images)),
    keepOnly: (tabIds) => {
      db.delete(conversation).where(notInArray(conversation.tabId, [...tabIds])).run();
    },
  };

  return {
    conversations,
    load,
    save,
    close: () => {
      sqlite.close();
    },
  };
};
