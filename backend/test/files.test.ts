import assert from "node:assert/strict";
import { mkdtemp, readFile, readdir, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import { basename, dirname, join } from "node:path";
import { test } from "node:test";
import fc from "fast-check";
import { receiveFile, type Piece } from "../src/host/files.ts";

const none = new Uint8Array();

async function* sent(name: string, parts: readonly Uint8Array[], cut = false): AsyncGenerator<Piece> {
  yield await Promise.resolve({ name, data: none });
  for (const data of parts) {
    yield { name: "", data };
  }
  if (cut) {
    throw new Error("the connection went");
  }
}

await test("a file from another machine arrives whole under its own name, always inside deskd's folder, and one cut off leaves nothing", async () => {
  const root = await mkdtemp(join(tmpdir(), "desk-files-"));
  try {
    const names = fc.oneof(fc.constantFrom("../../etc/passwd", "/abs/olute", "..", String.raw`a\..\b.txt`, "видео ролик.mp4"), fc.string({ minLength: 1, maxLength: 40 }));
    await fc.assert(
      fc.asyncProperty(names, fc.array(fc.uint8Array({ maxLength: 5000 }), { maxLength: 6 }), async (name, parts) => {
        const path = await receiveFile(root, sent(name, parts));
        assert.equal(dirname(dirname(path)), root);
        assert.deepEqual(new Uint8Array(await readFile(path)), new Uint8Array(Buffer.concat(parts)));
      }),
      { numRuns: 60 },
    );
    assert.equal(basename(await receiveFile(root, sent("видео ролик.mp4", []))), "видео ролик.mp4");
    const before = await readdir(root);
    await assert.rejects(receiveFile(root, sent("big.mp4", [new Uint8Array(10)], true)));
    assert.deepEqual(await readdir(root), before);
  } finally {
    await rm(root, { recursive: true, force: true });
  }
});
