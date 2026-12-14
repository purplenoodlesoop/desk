import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import { test } from "node:test";
import fc from "fast-check";
import { createTranscript } from "../src/claude/transcript.ts";

const key = (data: Uint8Array): string => createHash("sha256").update(data).digest("hex");

await test("a user message's images come back as the keys of the bytes it carried, in order", () => {
  fc.assert(
    fc.property(fc.array(fc.uint8Array({ minLength: 1, maxLength: 64 }), { maxLength: 4 }), fc.string({ minLength: 1 }), (images, text) => {
      const kept = new Map<string, Uint8Array>();
      const transcript = createTranscript((_, data) => {
        kept.set(key(data), data);
        return key(data);
      });
      const content = [
        ...images.map((data) => ({
          type: "image",
          source: { type: "base64", media_type: "image/png", data: Buffer.from(data).toString("base64") },
        })),
        { type: "text", text },
      ];
      const items = transcript.user("u", { role: "user", content }, "", undefined, new Date(0));
      const user = items.find((item) => item.content.case === "userText");
      assert.deepEqual(
        user?.userImageKeys.map((each) => [...(kept.get(each) ?? [])]),
        images.map((data) => [...data]),
      );
      assert.equal(user?.userImageCount, images.length);
    }),
  );
});
