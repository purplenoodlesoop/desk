CREATE TABLE `spend` (
	`owner` text PRIMARY KEY NOT NULL,
	`week` text NOT NULL,
	`spent` real NOT NULL,
	`seen` real
);
