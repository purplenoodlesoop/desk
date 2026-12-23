import { create } from "@bufbuild/protobuf";
import assert from "node:assert/strict";
import { test } from "node:test";
import fc from "fast-check";
import { pageOf } from "../src/claude/pages.ts";
import { ItemSchema, ToolCallSchema, type Item } from "../src/gen/desk/v1/claude_pb.js";

type Kind = "prompt" | "reply" | "call" | "child";

const itemOf = (kind: Kind, at: number, size: number): Item => {
  const text = "x".repeat(size);
  const id = String(at);
  switch (kind) {
    case "prompt": {
      return create(ItemSchema, { id, content: { case: "userText", value: text } });
    }
    case "reply": {
      return create(ItemSchema, { id, content: { case: "assistantText", value: text } });
    }
    case "call": {
      return create(ItemSchema, { id, content: { case: "toolCall", value: create(ToolCallSchema, { toolUseId: id, name: "Bash", summary: "s", result: text }) } });
    }
    case "child": {
      return create(ItemSchema, { id, parentToolUseId: "some-agent", content: { case: "userText", value: text } });
    }
  }
};

const conversation = fc
  .array(fc.record({ kind: fc.constantFrom<Kind>("prompt", "reply", "call", "child"), size: fc.constantFrom(0, 10, 2000, 90_000) }), { maxLength: 400 })
  .map((items) => items.map(({ kind, size }, at) => itemOf(kind, at, size)));

await test("the pages of a conversation, newest first, are the whole of it in whole turns, whatever its length", () => {
  fc.assert(
    fc.property(conversation, (items) => {
      const loaded: Item[] = [];
      for (let more = true; more; ) {
        const page = pageOf(items, loaded[0]?.id ?? "", false);
        assert.ok(page !== undefined);
        assert.ok(page.items.length > 0 || items.length === 0);
        if (page.earlier) {
          const first = page.items[0];
          assert.ok(first?.content.case === "userText" && first.parentToolUseId === "", "a page starts with a prompt");
        }
        loaded.unshift(...page.items);
        more = page.earlier;
      }
      assert.deepEqual(loaded, items);
    }),
    { numRuns: 60 },
  );
  assert.equal(pageOf([itemOf("prompt", 1, 1)], "gone", false), undefined);
});

await test("a brief page leaves out only what is folded shut and large, and says so", () => {
  const items = [itemOf("prompt", 1, 5000), itemOf("call", 2, 5000), itemOf("call", 3, 10), itemOf("reply", 4, 5000)];
  const page = pageOf(items, "", true);
  assert.deepEqual([page?.items[0], page?.items[2], page?.items[3]], [items[0], items[2], items[3]]);
  const trimmed = page?.items[1]?.content;
  assert.ok(trimmed?.case === "toolCall");
  assert.deepEqual([trimmed.value.trimmed, trimmed.value.result, trimmed.value.name, trimmed.value.summary], [true, "", "Bash", "s"]);
});
