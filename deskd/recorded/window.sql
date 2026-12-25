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
INSERT INTO attachments VALUES('id9',0,'image/png','1111111111111111111111111111111111111111111111111111111111111111');
INSERT INTO attachments VALUES('id9',1,'image/png','2222222222222222222222222222222222222222222222222222222222222222');
INSERT INTO attachments VALUES('id20',0,'image/png','1111111111111111111111111111111111111111111111111111111111111111');
INSERT INTO attachments VALUES('id20',1,'image/png','2222222222222222222222222222222222222222222222222222222222222222');
INSERT INTO attachments VALUES('id14',0,'image/png','1111111111111111111111111111111111111111111111111111111111111111');
INSERT INTO attachments VALUES('id14',1,'image/png','2222222222222222222222222222222222222222222222222222222222222222');
INSERT INTO attachments VALUES('id30',0,'image/png','1111111111111111111111111111111111111111111111111111111111111111');
INSERT INTO attachments VALUES('id30',1,'image/png','2222222222222222222222222222222222222222222222222222222222222222');
INSERT INTO attachments VALUES('id34',0,'image/png','1111111111111111111111111111111111111111111111111111111111111111');
INSERT INTO attachments VALUES('id34',1,'image/png','2222222222222222222222222222222222222222222222222222222222222222');
INSERT INTO attachments VALUES('id18-b',0,'image/png','3333333333333333333333333333333333333333333333333333333333333333');
INSERT INTO attachments VALUES('id14-b',0,'image/png','3333333333333333333333333333333333333333333333333333333333333333');
INSERT INTO attachments VALUES('id32-b',0,'image/png','3333333333333333333333333333333333333333333333333333333333333333');
CREATE TABLE `drafts` (
	`tab_id` text PRIMARY KEY NOT NULL,
	`text` text NOT NULL,
	FOREIGN KEY (`tab_id`) REFERENCES `tabs`(`id`) ON UPDATE no action ON DELETE cascade
);
INSERT INTO drafts VALUES('id9','');
INSERT INTO drafts VALUES('id20','draft id20');
INSERT INTO drafts VALUES('id14','draft id14');
INSERT INTO drafts VALUES('id30','draft id30');
INSERT INTO drafts VALUES('id34','draft id34');
CREATE TABLE `projects` (
	`id` text PRIMARY KEY NOT NULL,
	`folder` text NOT NULL,
	`name` text NOT NULL,
	`position` integer NOT NULL,
	`focused_tab` text,
	`zoomed_tab` text
, `folding` text DEFAULT 'auto' NOT NULL);
INSERT INTO projects VALUES('id8','/work/id8','id8',0,'id9',NULL,'auto');
INSERT INTO projects VALUES('id11','/work/id11','id11',1,'id14',NULL,'auto');
INSERT INTO projects VALUES('id16','/work/id16','id16',2,'id30',NULL,'auto');
INSERT INTO projects VALUES('id25','/work/id25','id25',3,'id34',NULL,'auto');
CREATE TABLE `queued` (
	`id` text PRIMARY KEY NOT NULL,
	`tab_id` text NOT NULL,
	`position` integer NOT NULL,
	`text` text NOT NULL,
	FOREIGN KEY (`tab_id`) REFERENCES `tabs`(`id`) ON UPDATE no action ON DELETE cascade
);
INSERT INTO queued VALUES('id18-b','id18',0,'first');
INSERT INTO queued VALUES('id18-a','id18',1,'second');
INSERT INTO queued VALUES('id14-b','id14',0,'first');
INSERT INTO queued VALUES('id14-a','id14',1,'second');
INSERT INTO queued VALUES('id32-b','id32',0,'first');
INSERT INTO queued VALUES('id32-a','id32',1,'second');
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
INSERT INTO split_nodes VALUES('id1','window',NULL,0,'branch','column',0.5,NULL);
INSERT INTO split_nodes VALUES('id26:shown','window','id1',0,'branch','row',0.5,NULL);
INSERT INTO split_nodes VALUES('window/@forge/p1/r1','window','id26:shown',0,'leaf',NULL,NULL,'@forge/p1/r1');
INSERT INTO split_nodes VALUES('id29','window','id26:shown',1,'branch','column',0.5,NULL);
INSERT INTO split_nodes VALUES('window/id28','window','id29',0,'leaf',NULL,NULL,'id28');
INSERT INTO split_nodes VALUES('id31','window','id29',1,'branch','row',0.5,NULL);
INSERT INTO split_nodes VALUES('window/id22','window','id31',0,'leaf',NULL,NULL,'id22');
INSERT INTO split_nodes VALUES('id33','window','id31',1,'branch','row',0.5,NULL);
INSERT INTO split_nodes VALUES('window/id30','window','id33',0,'leaf',NULL,NULL,'id30');
INSERT INTO split_nodes VALUES('window/id34','window','id33',1,'leaf',NULL,NULL,'id34');
INSERT INTO split_nodes VALUES('id36','window','id1',1,'branch','row',0.5,NULL);
INSERT INTO split_nodes VALUES('window/@work Mac/p1/r4','window','id36',0,'leaf',NULL,NULL,'@work Mac/p1/r4');
INSERT INTO split_nodes VALUES('id37:shown','window','id36',1,'branch','row',0.5,NULL);
INSERT INTO split_nodes VALUES('window/id14','window','id37:shown',0,'leaf',NULL,NULL,'id14');
INSERT INTO split_nodes VALUES('id37','window','id37:shown',1,'branch','column',0.5,NULL);
INSERT INTO split_nodes VALUES('window/@forge/p2/r3','window','id37',0,'leaf',NULL,NULL,'@forge/p2/r3');
INSERT INTO split_nodes VALUES('window/id9','window','id37',1,'leaf',NULL,NULL,'id9');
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
INSERT INTO tabs VALUES('id9','id8',0,'claude','id9','named 0 «ё»','s1','opus','high','plan',NULL,1,NULL,'{"source":"loop","ticket":"0"}',unistr('Be brief.\u000a'),'/elsewhere');
INSERT INTO tabs VALUES('id18','id8',1,'claude','id18',NULL,NULL,NULL,NULL,NULL,NULL,0,NULL,NULL,NULL,NULL);
INSERT INTO tabs VALUES('id20','id8',2,'agent','id20',NULL,'s2','auto',NULL,'bypassPermissions',NULL,1,'kiro',NULL,NULL,NULL);
INSERT INTO tabs VALUES('id22','id8',3,'shell','id22','named 3 «ё»',NULL,NULL,NULL,NULL,'claude auth login',0,NULL,NULL,NULL,NULL);
INSERT INTO tabs VALUES('id14','id11',0,'shell','id14',NULL,NULL,NULL,NULL,NULL,NULL,0,NULL,'{"source":"loop","ticket":"4"}',unistr('Be brief.\u000a'),'/elsewhere');
INSERT INTO tabs VALUES('id28','id11',1,'claude','id28',NULL,'s1','opus','high','plan',NULL,1,NULL,NULL,NULL,NULL);
INSERT INTO tabs VALUES('id30','id16',0,'claude','id30','named 6 «ё»',NULL,NULL,NULL,NULL,NULL,0,NULL,NULL,NULL,NULL);
INSERT INTO tabs VALUES('id32','id25',0,'agent','id32',NULL,'s2','auto',NULL,'bypassPermissions',NULL,1,'kiro',NULL,NULL,NULL);
INSERT INTO tabs VALUES('id34','id25',1,'shell','id34',NULL,NULL,NULL,NULL,NULL,'claude auth login',0,NULL,'{"source":"loop","ticket":"8"}',unistr('Be brief.\u000a'),'/elsewhere');
CREATE TABLE `window_layout` (
	`id` integer PRIMARY KEY NOT NULL,
	`focused_project` text,
	`zoomed_project` text
, `sidebar_width` real, `sidebar_collapsed` integer DEFAULT false NOT NULL, `focused_tab` text, `zoomed_tab` text, `folded_machines` text);
INSERT INTO window_layout VALUES(1,NULL,NULL,160.0,1,'@forge/p2/r3',NULL,'["forge"]');
CREATE TABLE `spend` (
	`owner` text PRIMARY KEY NOT NULL,
	`week` text NOT NULL,
	`spent` real NOT NULL,
	`seen` real
);
INSERT INTO spend VALUES('*','2026-12-19T22:00:00.000Z',4.25,NULL);
INSERT INTO spend VALUES('id9','2026-12-19T22:00:00.000Z',1.5,2.0);
INSERT INTO spend VALUES('id18','2026-12-19T22:00:00.000Z',1.5,2.0);
CREATE TABLE `conversation` (
	`tab_id` text NOT NULL,
	`item_id` text NOT NULL,
	`position` integer NOT NULL,
	`item` blob NOT NULL,
	`images` text,
	PRIMARY KEY(`tab_id`, `item_id`)
);
INSERT INTO conversation VALUES('a','2',1,X'0a0132521068616c662c207468656e2077686f6c65',NULL);
INSERT INTO conversation VALUES('a','1',0,X'0a0131520568656c6c6fa00101aa010473686f74','["shot"]');
INSERT INTO conversation VALUES('b','1',0,X'0a013152096f7468657220746162',NULL);
COMMIT;
