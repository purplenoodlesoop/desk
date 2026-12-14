import { createHash } from "node:crypto";
import { mkdirSync, readFileSync, readdirSync, rmSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import type { Attachment } from "../claude/queue.ts";

export type Images = {
  readonly put: (mediaType: string, data: Uint8Array) => Attachment;
  readonly bytes: (attachment: Attachment) => Uint8Array;
  readonly keepOnly: (files: ReadonlySet<string>) => void;
};

export const createImages = (dir: string): Images => {
  mkdirSync(dir, { recursive: true, mode: 0o700 });
  const cache = new Map<string, Uint8Array>();
  return {
    put: (mediaType, data) => {
      const file = createHash("sha256").update(data).digest("hex");
      if (!cache.has(file)) {
        writeFileSync(join(dir, file), data, { mode: 0o600 });
        cache.set(file, data);
      }
      return { mediaType, file };
    },
    bytes: (attachment) => {
      const cached = cache.get(attachment.file);
      if (cached !== undefined) {
        return cached;
      }
      try {
        const data = new Uint8Array(readFileSync(join(dir, attachment.file)));
        cache.set(attachment.file, data);
        return data;
      } catch {
        return new Uint8Array();
      }
    },
    keepOnly: (files) => {
      for (const file of readdirSync(dir)) {
        if (!files.has(file)) {
          rmSync(join(dir, file), { force: true });
          cache.delete(file);
        }
      }
    },
  };
};
