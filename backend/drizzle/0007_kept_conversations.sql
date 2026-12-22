CREATE TABLE `conversation` (
	`tab_id` text NOT NULL,
	`item_id` text NOT NULL,
	`position` integer NOT NULL,
	`item` blob NOT NULL,
	`images` text,
	PRIMARY KEY(`tab_id`, `item_id`)
);
