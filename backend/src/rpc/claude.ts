import { create } from "@bufbuild/protobuf";
import { timestampFromMs } from "@bufbuild/protobuf/wkt";
import type { ServiceImpl } from "@connectrpc/connect";
import { asImageMediaType, type OutgoingImage } from "../claude/messages.ts";
import type { Answer } from "../claude/requests.ts";
import type { Desk } from "../desk.ts";
import {
  ModelSchema,
  Priority,
  SessionSummarySchema,
  type AnswerRequest,
  type Claude,
  type Image,
} from "../gen/desk/v1/claude_pb.js";
import type { Images } from "../host/images.ts";
import { RefusedError } from "../refused.ts";

const outgoing = (images: readonly Image[]): readonly OutgoingImage[] =>
  images.map((image) => {
    const mediaType = asImageMediaType(image.mediaType);
    if (mediaType === undefined) {
      throw new RefusedError("invalid", `Images must be JPEG, PNG, GIF or WebP, not ${image.mediaType}`);
    }
    return { mediaType, data: image.data };
  });

const answerOf = (answer: AnswerRequest["answer"]): Answer => {
  switch (answer.case) {
    case "allow": {
      return { kind: "allow" };
    }
    case "deny": {
      return { kind: "deny", message: answer.value.message };
    }
    case "answers": {
      return { kind: "answers", answers: answer.value.answers };
    }
    case undefined: {
      throw new RefusedError("invalid", "Say what the answer is");
    }
  }
};

export const claudeService = (desk: Desk, images: Images): ServiceImpl<typeof Claude> => ({
  send: async (request) => ({
    queuedId: await desk
      .session(request.tabId)
      .send(request.text, outgoing(request.images), request.priority === Priority.NOW),
  }),
  editQueued: (request) => {
    desk.session(request.tabId).editQueued(request.queuedId, request.text);
    return {};
  },
  reorderQueued: (request) => {
    desk.session(request.tabId).reorderQueued(request.queuedIds);
    return {};
  },
  dropQueued: (request) => {
    desk.session(request.tabId).dropQueued(request.queuedId);
    return {};
  },
  interrupt: async (request) => {
    await desk.session(request.tabId).interrupt();
    return {};
  },
  answer: (request) => {
    desk.session(request.tabId).answer(request.requestId, answerOf(request.answer));
    return {};
  },
  setPermissionMode: async (request) => {
    await desk.session(request.tabId).setPermissionMode(request.mode);
    return {};
  },
  setModel: async (request) => {
    await desk.session(request.tabId).setModel(request.model);
    return {};
  },
  setEffort: async (request) => {
    await desk.session(request.tabId).setEffort(request.effort);
    return {};
  },
  listModels: async (request) => ({
    models: (await desk.session(request.tabId).models()).map((model) =>
      create(ModelSchema, {
        value: model.value,
        displayName: model.displayName,
        efforts: [...(model.supportedEffortLevels ?? [])],
      }),
    ),
  }),
  reconnectMcp: async (request) => {
    await desk.session(request.tabId).reconnectMcp(request.name);
    return {};
  },
  toggleMcp: async (request) => {
    await desk.session(request.tabId).toggleMcp(request.name, request.enabled);
    return {};
  },
  saveDraft: (request) => {
    const draft = request.draft;
    desk.session(request.tabId).saveDraft({
      text: draft?.text ?? "",
      images: outgoing(draft?.images ?? []).map((image) => images.put(image.mediaType, image.data)),
    });
    return {};
  },
  savePaste: async (request) => ({ path: await desk.savePaste(request.text) }),
  history: async (request) => {
    const session = desk.session(request.tabId);
    await session.history();
    return { items: [...session.items()], state: session.state(), sequence: desk.sequence() };
  },
  readImage: (request) => {
    const data = /^[0-9a-f]{64}$/u.test(request.key) ? images.bytes({ mediaType: "", file: request.key }) : new Uint8Array();
    if (data.length === 0) {
      throw new RefusedError("notFound", "That image is no longer kept");
    }
    return { image: { mediaType: "", data } };
  },
  readRunOutput: (request) => desk.session(request.tabId).readRunOutput(request.runId),
  stopRun: async (request) => {
    await desk.session(request.tabId).stopRun(request.runId);
    return {};
  },
  prompts: async (request) => ({ prompts: [...(await desk.session(request.tabId).prompts())] }),
  listSessions: async (request) => ({
    sessions: (await desk.listSessions(request.projectId)).map((info) =>
      create(SessionSummarySchema, {
        sessionId: info.sessionId,
        title: info.customTitle ?? info.summary,
        lastModified: timestampFromMs(info.lastModified),
      }),
    ),
  }),
});
