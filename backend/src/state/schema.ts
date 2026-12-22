import { blob, integer, primaryKey, real, sqliteTable, text } from "drizzle-orm/sqlite-core";

export const projects = sqliteTable("projects", {
  id: text().primaryKey(),
  folder: text().notNull(),
  name: text().notNull(),
  position: integer().notNull(),
  focusedTab: text("focused_tab"),
  /* Read only to bring an old workspace over (see fromLegacy). */
  zoomedTab: text("zoomed_tab"),
  folding: text({ enum: ["auto", "open", "closed"] }).notNull().default("auto"),
});

export const tabs = sqliteTable("tabs", {
  id: text().primaryKey(),
  projectId: text("project_id")
    .notNull()
    .references(() => projects.id, { onDelete: "cascade" }),
  position: integer().notNull(),
  kind: text({ enum: ["claude", "shell", "agent"] }).notNull(),
  name: text().notNull(),
  customName: text("custom_name"),
  sessionId: text("session_id"),
  model: text(),
  effort: text(),
  permissionMode: text("permission_mode"),
  command: text(),
  agent: text(),
  running: integer({ mode: "boolean" }).notNull().default(false),
  /* JSON of the labels a program gave the tab, and its instructions and
     working folder (see layout/workspace.ts Tab). */
  labels: text(),
  instructions: text(),
  cwd: text(),
});

export const splitNodes = sqliteTable("split_nodes", {
  id: text().primaryKey(),
  owner: text().notNull(),
  parent: text(),
  slot: integer().notNull(),
  kind: text({ enum: ["leaf", "branch"] }).notNull(),
  axis: text({ enum: ["row", "column"] }),
  ratio: real(),
  leaf: text(),
});

export const windowLayout = sqliteTable("window_layout", {
  id: integer().primaryKey(),
  /* Read only to bring an old workspace over (see fromLegacy). */
  focusedProject: text("focused_project"),
  zoomedProject: text("zoomed_project"),
  focusedTab: text("focused_tab"),
  zoomedTab: text("zoomed_tab"),
  sidebarWidth: real("sidebar_width"),
  sidebarCollapsed: integer("sidebar_collapsed", { mode: "boolean" }).notNull().default(false),
  /* JSON list of the machines the sidebar folds away. */
  foldedMachines: text("folded_machines"),
});

export const drafts = sqliteTable("drafts", {
  tabId: text("tab_id")
    .primaryKey()
    .references(() => tabs.id, { onDelete: "cascade" }),
  text: text().notNull(),
});

export const queued = sqliteTable("queued", {
  id: text().primaryKey(),
  tabId: text("tab_id")
    .notNull()
    .references(() => tabs.id, { onDelete: "cascade" }),
  position: integer().notNull(),
  text: text().notNull(),
});

export const attachments = sqliteTable(
  "attachments",
  {
    owner: text().notNull(),
    position: integer().notNull(),
    mediaType: text("media_type").notNull(),
    file: text().notNull(),
  },
  (table) => [primaryKey({ columns: [table.owner, table.position] })],
);

/* What each Claude tab, and all of desk ("*"), spent of the weekly limit in
   the week named by its reset (see status/spend.ts). Rows outlive their tab
   row, which every save writes anew. */
export const spend = sqliteTable("spend", {
  owner: text().primaryKey(),
  week: text().notNull(),
  spent: real().notNull(),
  seen: real(),
});

/* Agent tabs' conversations, one row an item as the app's contract encodes
   it: an agent replays its own only by running. Rows outlive their tab row,
   which every save writes anew. */
export const conversation = sqliteTable(
  "conversation",
  {
    tabId: text("tab_id").notNull(),
    itemId: text("item_id").notNull(),
    position: integer().notNull(),
    item: blob({ mode: "buffer" }).notNull(),
    /* JSON of the keys of its images, which are kept while it is. */
    images: text(),
  },
  (table) => [primaryKey({ columns: [table.tabId, table.itemId] })],
);
