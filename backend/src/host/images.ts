import { createHash } from "node:crypto";
import { existsSync, mkdirSync, readFileSync, readdirSync, rmSync, writeFileSync } from "node:fs";
import { readFile } from "node:fs/promises";
import { join } from "node:path";
import type { Attachment } from "../claude/queue.ts";

export type Images = {
  readonly put: (mediaType: string, data: Uint8Array) => Attachment;
  readonly kept: (file: string) => boolean;
  readonly bytes: (attachment: Attachment) => Uint8Array;
  readonly read: (file: string) => Promise<Uint8Array | undefined>;
  readonly keepOnly: (files: ReadonlySet<string>) => void;
};

export const isImageKey = (key: string): boolean => /^[0-9a-f]{64}$/u.test(key);

export const createImages = (dir: string): Images => {
  mkdirSync(dir, { recursive: true, mode: 0o700 });
  const path = (file: string): string => join(dir, file);
  return {
    put: (mediaType, data) => {
      const file = createHash("sha256").update(data).digest("hex");
      if (!existsSync(path(file))) {
        writeFileSync(path(file), data, { mode: 0o600 });
      }
      return { mediaType, file };
    },
    kept: (file) => isImageKey(file) && existsSync(path(file)),
    bytes: (attachment) => {
      if (!isImageKey(attachment.file)) {
        return new Uint8Array();
      }
      try {
        return new Uint8Array(readFileSync(path(attachment.file)));
      } catch {
        return new Uint8Array();
      }
    },
    read: async (file) => {
      if (!isImageKey(file)) {
        return undefined;
      }
      try {
        return new Uint8Array(await readFile(path(file)));
      } catch {
        return undefined;
      }
    },
    keepOnly: (files) => {
      for (const file of readdirSync(dir)) {
        if (!files.has(file)) {
          rmSync(path(file), { force: true });
        }
      }
    },
  };
};
