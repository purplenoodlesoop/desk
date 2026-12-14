CREATE TABLE `attachments` (
	`owner` text NOT NULL,
	`position` integer NOT NULL,
	`media_type` text NOT NULL,
	`file` text NOT NULL,
	PRIMARY KEY(`owner`, `position`)
);
--> statement-breakpoint
CREATE TABLE `drafts` (
	`tab_id` text PRIMARY KEY NOT NULL,
	`text` text NOT NULL,
	FOREIGN KEY (`tab_id`) REFERENCES `tabs`(`id`) ON UPDATE no action ON DELETE cascade
);
--> statement-breakpoint
CREATE TABLE `projects` (
	`id` text PRIMARY KEY NOT NULL,
	`folder` text NOT NULL,
	`name` text NOT NULL,
	`position` integer NOT NULL,
	`focused_tab` text,
	`zoomed_tab` text
);
--> statement-breakpoint
CREATE TABLE `queued` (
	`id` text PRIMARY KEY NOT NULL,
	`tab_id` text NOT NULL,
	`position` integer NOT NULL,
	`text` text NOT NULL,
	FOREIGN KEY (`tab_id`) REFERENCES `tabs`(`id`) ON UPDATE no action ON DELETE cascade
);
--> statement-breakpoint
CREATE TABLE `split_nodes` (
	`id` text PRIMARY KEY NOT NULL,
	`owner` text NOT NULL,
	`parent` text,
	`slot` integer NOT NULL,
	`kind` text NOT NULL,
	`axis` text,
	`ratio` real,
	`leaf` text
);
--> statement-breakpoint
CREATE TABLE `tabs` (
	`id` text PRIMARY KEY NOT NULL,
	`project_id` text NOT NULL,
	`position` integer NOT NULL,
	`kind` text NOT NULL,
	`name` text NOT NULL,
	`custom_name` text,
	`session_id` text,
	`model` text,
	`effort` text,
	`permission_mode` text,
	`command` text,
	`running` integer DEFAULT false NOT NULL,
	FOREIGN KEY (`project_id`) REFERENCES `projects`(`id`) ON UPDATE no action ON DELETE cascade
);
--> statement-breakpoint
CREATE TABLE `window_layout` (
	`id` integer PRIMARY KEY NOT NULL,
	`focused_project` text,
	`zoomed_project` text
);
