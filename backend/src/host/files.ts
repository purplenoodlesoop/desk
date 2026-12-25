import { randomUUID } from "node:crypto";
import { mkdir, open, rm } from "node:fs/promises";
import { basename, join } from "node:path";
import { RefusedError } from "../refused.ts";

/** A part of a file from another machine: its name comes first, then bytes. */
export type Piece = { readonly name: string; readonly data: Uint8Array };

/** The file's own name and nothing else of what it was called: never a way
    out of the folder made for it. */
export const plainName = (name: string): string => {
  const last = basename(name.replaceAll("\\", "/")).replaceAll("\0", "");
  return last === "" || last === "." || last === ".." ? "file" : last;
};

/**
 * Writes a file as it arrives, under its own name in a folder of its own, so
 * two of one name never meet. One cut off on the way leaves nothing behind.
 */
export const receiveFile = async (root: string, pieces: AsyncIterable<Piece>): Promise<string> => {
  const incoming = pieces[Symbol.asyncIterator]();
  const first = await incoming.next();
  if (first.done === true || first.value.name === "") {
    throw new RefusedError("invalid", "A file starts with its name");
  }
  const folder = join(root, randomUUID().slice(0, 8));
  await mkdir(folder, { recursive: true, mode: 0o700 });
  const path = join(folder, plainName(first.value.name));
  try {
    const file = await open(path, "wx", 0o600);
    try {
      for (let next: IteratorResult<Piece> = first; next.done !== true; next = await incoming.next()) {
        await file.writeFile(next.value.data);
      }
    } finally {
      await file.close();
    }
    return path;
  } catch (error) {
    await rm(folder, { recursive: true, force: true });
    throw error;
  }
};
