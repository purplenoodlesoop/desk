import assert from "node:assert/strict";
import { test } from "node:test";
import fc from "fast-check";
import { resultMessage, settle } from "./fake-sdk.ts";
import { harness } from "./session-harness.ts";

type Command =
  | { readonly kind: "send"; readonly text: string }
  | { readonly kind: "edit"; readonly pick: number; readonly text: string }
  | { readonly kind: "reorder"; readonly keys: readonly number[] }
  | { readonly kind: "drop"; readonly pick: number }
  | { readonly kind: "turnEnds" };

const command: fc.Arbitrary<Command> = fc.oneof(
  { weight: 4, arbitrary: fc.string({ maxLength: 8 }).map<Command>((text) => ({ kind: "send", text: `m:${text}` })) },
  { weight: 1, arbitrary: fc.record({ pick: fc.nat(), text: fc.string({ maxLength: 8 }) }).map<Command>((value) => ({ kind: "edit", ...value, text: `e:${value.text}` })) },
  { weight: 1, arbitrary: fc.array(fc.nat(), { maxLength: 10 }).map<Command>((keys) => ({ kind: "reorder", keys })) },
  { weight: 1, arbitrary: fc.nat().map<Command>((pick) => ({ kind: "drop", pick })) },
  { weight: 3, arbitrary: fc.constant<Command>({ kind: "turnEnds" }) },
);

const textOf = (message: { readonly message: { readonly content: unknown } }): string => {
  const { content } = message.message;
  return Array.isArray(content)
    ? content.flatMap((block: { readonly type?: string; readonly text?: string }) => (block.type === "text" && block.text !== undefined ? [block.text] : [])).join("")
    : String(content);
};

await test("queued messages are sent exactly once each, in the order shown, as turns end", async () => {
  await fc.assert(
    fc.asyncProperty(fc.array(command, { maxLength: 40 }), async (commands) => {
      const { session, processes } = harness({});
      const model = { working: false, shown: [] as { id: string; text: string }[], expected: [] as string[] };
      const endTurn = async (): Promise<void> => {
        processes[0]?.emit(resultMessage("session"));
        await settle();
        model.working = false;
        const head = model.shown.shift();
        if (head !== undefined) {
          model.expected.push(head.text);
          model.working = true;
        }
      };
      for (const each of commands) {
        switch (each.kind) {
          case "send": {
            const queuedId = await session.send(each.text, [], false);
            if (model.working) {
              assert.notEqual(queuedId, "");
              model.shown.push({ id: queuedId, text: each.text });
            } else {
              assert.equal(queuedId, "");
              model.expected.push(each.text);
              model.working = true;
            }
            break;
          }
          case "edit": {
            const target = model.shown[each.pick % Math.max(1, model.shown.length)];
            if (target !== undefined) {
              session.editQueued(target.id, each.text);
              target.text = each.text;
            }
            break;
          }
          case "reorder": {
            const order = model.shown
              .map((message, index) => ({ message, key: each.keys[index] ?? index }))
              .toSorted((a, b) => a.key - b.key)
              .map((entry) => entry.message);
            session.reorderQueued(order.map((message) => message.id));
            model.shown = order;
            break;
          }
          case "drop": {
            const target = model.shown[each.pick % Math.max(1, model.shown.length)];
            if (target !== undefined) {
              session.dropQueued(target.id);
              model.shown = model.shown.filter((message) => message.id !== target.id);
            }
            break;
          }
          case "turnEnds": {
            if (model.working) {
              await endTurn();
            }
            break;
          }
        }
        assert.deepEqual(
          session.state().queue.map((message) => message.text),
          model.shown.map((message) => message.text),
        );
      }
      while (model.working) {
        await endTurn();
      }
      await settle();
      assert.deepEqual((processes[0]?.received ?? []).map(textOf), model.expected);
      session.close();
      return undefined;
    }),
    { numRuns: 150 },
  );
});
