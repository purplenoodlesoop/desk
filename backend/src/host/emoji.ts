import { execFile } from "node:child_process";
import { createReadStream } from "node:fs";
import { mkdir, rename, rm, stat } from "node:fs/promises";
import type { IncomingMessage, ServerResponse } from "node:http";
import { dirname } from "node:path";
import type { Log } from "./log.ts";

/** Where the phone fetches the Mac's emoji from, on deskd's HTTP/1.1 listener. */
export const emojiPath = "/emoji/apple.ttf";

/**
 * The Mac's own Apple Color Emoji, served to deskd's admitted peers (the
 * owner's phone) so desk there draws the same emoji. It never ships in an
 * app: each Mac serves its own copy, made once from the system font, one
 * face and one bitmap size (96 px), so it is a tenth of the system file.
 */
export type EmojiSource = {
  /** The system font, when this machine has one. */
  readonly font: string | undefined;
  /** The tool that makes the copy: `tool <font> <out>`. */
  readonly tool: string | undefined;
  /** Where the copy is kept. */
  readonly copy: string;
};

export const systemEmojiFont = "/System/Library/Fonts/Apple Color Emoji.ttc";

/** The byte range a `Range` header asks for, within a file of [size] bytes. */
export const rangeOf = (header: string | undefined, size: number): { readonly start: number; readonly end: number } | "bad" | undefined => {
  if (header === undefined) {
    return undefined;
  }
  const match = /^bytes=(\d+)-(\d*)$/u.exec(header.trim());
  if (match === null) {
    return "bad";
  }
  const start = Number(match[1]);
  const end = match[2] === undefined || match[2] === "" ? size - 1 : Math.min(Number(match[2]), size - 1);
  return start > end || start >= size ? "bad" : { start, end };
};

const run = (tool: string, args: readonly string[]): Promise<void> =>
  new Promise((done, fail) => {
    execFile(tool, args, { timeout: 300_000 }, (error) => {
      if (error === null) {
        done();
      } else {
        fail(new Error(error.message));
      }
    });
  });

/** Makes the copy once; later calls share the same work. */
export const emojiCopier = (source: EmojiSource, log: Log): (() => Promise<string | undefined>) => {
  let making: Promise<string | undefined> | undefined = undefined;
  const make = async (): Promise<string | undefined> => {
    const { font, tool, copy } = source;
    if (font === undefined || tool === undefined) {
      return undefined;
    }
    const existing = await stat(copy).catch(() => undefined);
    if (existing?.isFile() === true && existing.size > 0) {
      return copy;
    }
    const fresh = await stat(font).catch(() => undefined);
    if (fresh?.isFile() !== true) {
      return undefined;
    }
    await mkdir(dirname(copy), { recursive: true });
    const partial = `${copy}.part`;
    try {
      await run(tool, [font, partial]);
      await rename(partial, copy);
      log(`emoji: made ${copy} from ${font}`);
      return copy;
    } catch (error: unknown) {
      await rm(partial, { force: true });
      log(`emoji: could not make the copy: ${String(error)}`);
      return undefined;
    }
  };
  return () => {
    making ??= make().finally(() => {
      making = undefined;
    });
    return making;
  };
};

/**
 * Answers a GET or HEAD of [emojiPath] on deskd's HTTP/1.1 listener: the
 * whole copy, or the range asked for.
 */
export const serveEmoji = async (request: IncomingMessage, response: ServerResponse, copy: () => Promise<string | undefined>): Promise<void> => {
  const file = await copy();
  const info = file === undefined ? undefined : await stat(file).catch(() => undefined);
  if (file === undefined || info === undefined) {
    response.writeHead(404);
    response.end();
    return;
  }
  const size = info.size;
  const etag = `"${String(size)}-${String(Math.floor(info.mtimeMs))}"`;
  const asked = rangeOf(request.headers.range, size);
  if (asked === "bad") {
    response.writeHead(416, { "Content-Range": `bytes */${String(size)}` });
    response.end();
    return;
  }
  const { start, end } = asked ?? { start: 0, end: size - 1 };
  response.writeHead(asked === undefined ? 200 : 206, {
    "Content-Type": "font/ttf",
    "Content-Length": String(end - start + 1),
    "Accept-Ranges": "bytes",
    ETag: etag,
    ...(asked === undefined ? {} : { "Content-Range": `bytes ${String(start)}-${String(end)}/${String(size)}` }),
  });
  if (request.method === "HEAD") {
    response.end();
    return;
  }
  const stream = createReadStream(file, { start, end });
  stream.on("error", () => {
    response.end();
  });
  stream.pipe(response);
};
