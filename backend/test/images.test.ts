import assert from "node:assert/strict";
import { chmodSync, mkdtempSync, readdirSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { test } from "node:test";
import { create } from "@bufbuild/protobuf";
import type { HandlerContext } from "@connectrpc/connect";
import fc from "fast-check";
import { claudeTabState } from "../src/claude/state.ts";
import type { Desk } from "../src/desk.ts";
import {
  DraftSchema,
  ImageSchema,
  ReadImageRequestSchema,
  ReadImageResponseSchema,
  SaveDraftRequestSchema,
  SaveDraftResponseSchema,
} from "../src/gen/desk/v1/claude_pb.js";
import { createImages } from "../src/host/images.ts";
import { claudeService } from "../src/rpc/claude.ts";
import type { Draft } from "../src/state/store.ts";

const context = {} as unknown as HandlerContext;

const savedBy = (images: ReturnType<typeof createImages>): { readonly service: Service; readonly saved: () => Draft } => {
  const box: { draft: Draft } = { draft: { text: "", images: [] } };
  const desk = {
    session: () => ({
      saveDraft: (draft: Draft) => {
        box.draft = draft;
      },
    }),
  } as unknown as Desk;
  return { service: claudeService(desk, images), saved: () => box.draft };
};

type Service = ReturnType<typeof claudeService>;

const png = (from: { readonly data?: Uint8Array; readonly key?: string }): ReturnType<typeof create<typeof ImageSchema>> =>
  create(ImageSchema, { mediaType: "image/png", ...from });

const save = async (service: Service, draft: { readonly text?: string; readonly images: ReturnType<typeof png>[] }) =>
  create(SaveDraftResponseSchema, await service.saveDraft(create(SaveDraftRequestSchema, { tabId: "tab", draft: create(DraftSchema, draft) }), context));

const read = async (service: Service, key: string): Promise<readonly number[]> =>
  [...(create(ReadImageResponseSchema, await service.readImage(create(ReadImageRequestSchema, { key }), context)).image?.data ?? [])];

const stateOf = (draft: Draft): ReturnType<typeof claudeTabState> =>
  claudeTabState({
    tabId: "tab",
    sessionId: undefined,
    turn: "working",
    model: undefined,
    effort: undefined,
    permissionMode: undefined,
    context: undefined,
    mcpServers: [],
    tasks: [],
    queue: [{ id: "queued", text: "", images: draft.images }],
    draft,
    failure: undefined,
    slashCommands: [],
    suggestion: "",
    liveness: undefined,
    background: [],
    runs: [],
  });

await test("a pasted draft image rides in tab state as its key alone, and a restarted deskd serves it from disk", async () => {
  await fc.assert(
    fc.asyncProperty(fc.array(fc.uint8Array({ minLength: 1, maxLength: 256 }), { minLength: 1, maxLength: 4 }), async (pasted) => {
      const dir = mkdtempSync(join(tmpdir(), "desk-images-"));
      try {
        const first = savedBy(createImages(dir));
        const answer = await save(first.service, { text: "look", images: pasted.map((data) => png({ data })) });
        const keys = answer.draft?.images.map((image) => image.key) ?? [];
        assert.equal(keys.length, pasted.length);
        assert.ok((answer.draft?.images ?? []).every((image) => image.data.length === 0));

        const state = stateOf(first.saved());
        for (const images of [state.draft?.images ?? [], state.queue[0]?.images ?? []]) {
          assert.deepEqual(images.map((image) => image.key), keys);
          assert.ok(images.every((image) => image.data.length === 0 && image.mediaType === "image/png"));
        }

        for (const file of readdirSync(dir)) {
          chmodSync(join(dir, file), 0o400);
        }
        const restarted = savedBy(createImages(dir));
        await save(restarted.service, { images: [...keys.map((key) => png({ key })), ...pasted.map((data) => png({ data }))] });
        assert.deepEqual(restarted.saved().images.map((image) => image.file), [...keys, ...keys]);
        assert.deepEqual(
          await Promise.all(keys.map((key) => read(restarted.service, key))),
          pasted.map((data) => [...data]),
        );
      } finally {
        rmSync(dir, { recursive: true, force: true });
      }
    }),
    { numRuns: 25 },
  );
});

await test("a draft naming an image deskd no longer keeps is refused, not saved without it", async () => {
  const dir = mkdtempSync(join(tmpdir(), "desk-images-"));
  try {
    const { service } = savedBy(createImages(dir));
    await assert.rejects(save(service, { images: [png({ key: "0".repeat(64) })] }), /no longer kept/u);
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});
