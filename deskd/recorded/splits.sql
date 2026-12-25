PRAGMA foreign_keys=OFF;
BEGIN TRANSACTION;
CREATE TABLE IF NOT EXISTS "__drizzle_migrations" (
				id SERIAL PRIMARY KEY,
				hash text NOT NULL,
				created_at numeric
			);
INSERT INTO __drizzle_migrations VALUES(NULL,'edff7307889978418b509a42a07d8eb9ba3ca5f630d0ef7785d8b9678653eb79',1797202727422);
INSERT INTO __drizzle_migrations VALUES(NULL,'a4380bd6fdf6c7e025eb9f6486f77b1caa15733ec9ba10db9367cbeefc7d25cf',1797253797075);
INSERT INTO __drizzle_migrations VALUES(NULL,'2dc0f28bdf0703a91a91437985931cf1d7ca3507652772ff29a21328ea28c4ee',1797297199020);
INSERT INTO __drizzle_migrations VALUES(NULL,'58b5ad2294224ca75033a8ff9e19a9ddce4324b946f02d3a68e8d722a8990e6a',1797660000000);
INSERT INTO __drizzle_migrations VALUES(NULL,'489c2c0f5704533a9b24898f5f3e63d3983bd3d31449cd0ae8d75604040b3cfd',1797800000000);
INSERT INTO __drizzle_migrations VALUES(NULL,'206e22f36bf95bd84b3a63913b5285b7e542df7c8a1af12c8adb35ae59fa4915',1797810000000);
INSERT INTO __drizzle_migrations VALUES(NULL,'719d1d3f7f77554ef731e103ded644d0ab3dfafa7e35c69ba713969086f08d46',1797820000000);
INSERT INTO __drizzle_migrations VALUES(NULL,'c7b39be63a5dfdf2ccac164f1b815176a9b1d9f013376b8ca7275039ec182149',1797950863605);
CREATE TABLE `attachments` (
	`owner` text NOT NULL,
	`position` integer NOT NULL,
	`media_type` text NOT NULL,
	`file` text NOT NULL,
	PRIMARY KEY(`owner`, `position`)
);
CREATE TABLE `drafts` (
	`tab_id` text PRIMARY KEY NOT NULL,
	`text` text NOT NULL,
	FOREIGN KEY (`tab_id`) REFERENCES `tabs`(`id`) ON UPDATE no action ON DELETE cascade
);
CREATE TABLE `projects` (
	`id` text PRIMARY KEY NOT NULL,
	`folder` text NOT NULL,
	`name` text NOT NULL,
	`position` integer NOT NULL,
	`focused_tab` text,
	`zoomed_tab` text
, `folding` text DEFAULT 'auto' NOT NULL);
INSERT INTO projects VALUES('a','/a','a',0,'a2',NULL,'auto');
INSERT INTO projects VALUES('b','/b','b',1,'b1','b1','auto');
INSERT INTO projects VALUES('c','/c','c',2,'c1',NULL,'auto');
INSERT INTO projects VALUES('empty','/e','e',3,NULL,NULL,'auto');
CREATE TABLE `queued` (
	`id` text PRIMARY KEY NOT NULL,
	`tab_id` text NOT NULL,
	`position` integer NOT NULL,
	`text` text NOT NULL,
	FOREIGN KEY (`tab_id`) REFERENCES `tabs`(`id`) ON UPDATE no action ON DELETE cascade
);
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
INSERT INTO split_nodes VALUES('cards','window',NULL,0,'branch','column',0.4000000000000000222,NULL);
INSERT INTO split_nodes VALUES('top','window','cards',0,'branch','row',0.5,NULL);
INSERT INTO split_nodes VALUES('window/a','window','top',0,'leaf',NULL,NULL,'a');
INSERT INTO split_nodes VALUES('window/empty','window','top',1,'leaf',NULL,NULL,'empty');
INSERT INTO split_nodes VALUES('window/b','window','cards',1,'leaf',NULL,NULL,'b');
INSERT INTO split_nodes VALUES('in-a','a',NULL,0,'branch','row',0.5,NULL);
INSERT INTO split_nodes VALUES('a/a1','a','in-a',0,'leaf',NULL,NULL,'a1');
INSERT INTO split_nodes VALUES('a/a2','a','in-a',1,'leaf',NULL,NULL,'a2');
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
	`running` integer DEFAULT false NOT NULL, `agent` text, `labels` text, `instructions` text, `cwd` text,
	FOREIGN KEY (`project_id`) REFERENCES `projects`(`id`) ON UPDATE no action ON DELETE cascade
);
INSERT INTO tabs VALUES('a1','a',0,'claude','a1',NULL,NULL,NULL,NULL,NULL,NULL,0,NULL,NULL,NULL,NULL);
INSERT INTO tabs VALUES('a2','a',1,'claude','a2',NULL,NULL,NULL,NULL,NULL,NULL,0,NULL,NULL,NULL,NULL);
INSERT INTO tabs VALUES('a3','a',2,'shell','a3',NULL,NULL,NULL,NULL,NULL,NULL,0,NULL,NULL,NULL,NULL);
INSERT INTO tabs VALUES('b1','b',0,'claude','b1',NULL,NULL,NULL,NULL,NULL,NULL,0,NULL,NULL,NULL,NULL);
INSERT INTO tabs VALUES('c1','c',0,'claude','c1',NULL,NULL,NULL,NULL,NULL,NULL,0,NULL,NULL,NULL,NULL);
CREATE TABLE `window_layout` (
	`id` integer PRIMARY KEY NOT NULL,
	`focused_project` text,
	`zoomed_project` text
, `sidebar_width` real, `sidebar_collapsed` integer DEFAULT false NOT NULL, `focused_tab` text, `zoomed_tab` text, `folded_machines` text);
INSERT INTO window_layout VALUES(1,'b','b',220.0,0,NULL,NULL,NULL);
CREATE TABLE `spend` (
	`owner` text PRIMARY KEY NOT NULL,
	`week` text NOT NULL,
	`spent` real NOT NULL,
	`seen` real
);
CREATE TABLE `conversation` (
	`tab_id` text NOT NULL,
	`item_id` text NOT NULL,
	`position` integer NOT NULL,
	`item` blob NOT NULL,
	`images` text,
	PRIMARY KEY(`tab_id`, `item_id`)
);
COMMIT;
