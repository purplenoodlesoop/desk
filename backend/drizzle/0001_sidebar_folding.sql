ALTER TABLE `projects` ADD `folding` text DEFAULT 'auto' NOT NULL;--> statement-breakpoint
ALTER TABLE `window_layout` ADD `sidebar_width` real;--> statement-breakpoint
ALTER TABLE `window_layout` ADD `sidebar_collapsed` integer DEFAULT false NOT NULL;