import assert from "node:assert/strict";
import { mkdtemp, readFile, writeFile } from "node:fs/promises";
import { createServer, request as get } from "node:http";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { test } from "node:test";
import fc from "fast-check";
import { emojiCopier, emojiPath, rangeOf, serveEmoji } from "../src/host/emoji.ts";

await test("a Range header is read as the bytes it asks for, or refused when it asks past the end", () => {
  fc.assert(
    fc.property(fc.integer({ min: 1, max: 1_000_000 }), fc.nat(), fc.option(fc.nat(), { nil: undefined }), (size, start, end) => {
      const asked = rangeOf(`bytes=${String(start)}-${end === undefined ? "" : String(end)}`, size);
      if (start >= size || (end !== undefined && start > end)) {
        assert.equal(asked, "bad");
      } else {
        assert.deepEqual(asked, { start, end: Math.min(end ?? size - 1, size - 1) });
      }
    }),
  );
  assert.equal(rangeOf(undefined, 10), undefined);
  assert.equal(rangeOf("items=0-1", 10), "bad");
});

await test("the emoji copy is made once, then served whole or from where a download stopped", async () => {
  const dir = await mkdtemp(join(tmpdir(), "emoji-"));
  const font = join(dir, "system.ttc");
  await writeFile(font, "system font bytes");
  const tool = join(dir, "tool.sh");
  await writeFile(tool, '#!/bin/sh\nprintf "copy:%s" "$(cat "$1")" > "$2"\n', { mode: 0o755 });
  const copy = emojiCopier({ font, tool, copy: join(dir, "out", "apple-96.ttf") }, () => undefined);
  const [first, second] = await Promise.all([copy(), copy()]);
  assert.equal(first, second);
  assert.equal(await readFile(first ?? "", "utf8"), "copy:system font bytes");

  const server = createServer((req, res) => {
    serveEmoji(req, res, copy).catch(() => {
      res.end();
    });
  });
  await new Promise<void>((done) => {
    server.listen(0, "127.0.0.1", done);
  });
  const address = server.address();
  assert.ok(address !== null && typeof address === "object");
  const fetch = (range?: string) =>
    new Promise<{ status: number; body: string }>((done, fail) => {
      const req = get({ host: "127.0.0.1", port: address.port, path: emojiPath, headers: range === undefined ? {} : { range } }, (res) => {
        let body = "";
        res.on("data", (chunk: Buffer) => {
          body += chunk.toString();
        });
        res.on("end", () => {
          done({ status: res.statusCode ?? 0, body });
        });
      });
      req.on("error", fail);
      req.end();
    });
  assert.deepEqual(await fetch(), { status: 200, body: "copy:system font bytes" });
  assert.deepEqual(await fetch("bytes=5-"), { status: 206, body: "system font bytes" });
  assert.equal((await fetch("bytes=999-")).status, 416);
  server.close();

  const none = emojiCopier({ font: undefined, tool, copy: join(dir, "none.ttf") }, () => undefined);
  assert.equal(await none(), undefined);
});
