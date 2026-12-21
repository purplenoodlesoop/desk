import assert from "node:assert/strict";
import { test } from "node:test";
import { create } from "@bufbuild/protobuf";
import { timestampFromMs } from "@bufbuild/protobuf/wkt";
import { ItemSchema, type Item } from "../src/gen/desk/v1/claude_pb.js";
import { search, snippetOf } from "../src/claude/search.ts";

const said = (id: string, text: string, ms: number, owner = false, parent = ""): Item =>
  create(ItemSchema, {
    id,
    parentToolUseId: parent,
    at: timestampFromMs(ms),
    content: owner ? { case: "userText", value: text } : { case: "assistantText", value: text },
  });

await test("search finds the owner's words and the replies in every tab, newest first, never a tool's or a subagent's", () => {
  const hits = search("Ratio", [
    { tabId: "a", items: [said("1", "the ratio type", 1000, true), said("2", "a ratio inside", 5000, false, "toolu_1")] },
    {
      tabId: "b",
      items: [
        said("3", "Ratio stays", 3000),
        create(ItemSchema, { id: "4", content: { case: "toolCall", value: { name: "Bash", summary: "ratio" } } }),
      ],
    },
  ]);
  assert.deepEqual(
    hits.map((hit) => [hit.tabId, hit.itemId, hit.owner]),
    [
      ["b", "3", false],
      ["a", "1", true],
    ],
  );
  assert.deepEqual(search("  ", [{ tabId: "a", items: [said("1", "x", 1)] }]), []);
});

await test("a long conversation gives a few hits, so other tabs still show", () => {
  const many = Array.from({ length: 30 }, (_, index) => said(`m${String(index)}`, "word", 10_000 + index));
  const hits = search("word", [
    { tabId: "long", items: many },
    { tabId: "short", items: [said("s", "word", 1)] },
  ]);
  assert.equal(hits.filter((hit) => hit.tabId === "long").length, 5);
  assert.ok(hits.some((hit) => hit.tabId === "short"));
});

await test("a snippet is the match with its surroundings on one line, cut marks where cut", () => {
  const text = `${"a ".repeat(100)}needle\n\nhere${" b".repeat(100)}`;
  const snippet = snippetOf(text, text.indexOf("needle"), 6);
  assert.ok(snippet.startsWith("…") && snippet.endsWith("…"));
  assert.ok(snippet.includes("needle"));
  assert.ok(!snippet.includes("\n"));
  assert.equal(snippetOf("short needle", 6, 6), "short needle");
});
