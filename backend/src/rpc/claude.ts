import { create } from "@bufbuild/protobuf";
import { timestampFromMs } from "@bufbuild/protobuf/wkt";
import type { ServiceImpl } from "@connectrpc/connect";
import { asImageMediaType, type ImageMediaType, type OutgoingImage } from "../claude/messages.ts";
import { pageOf } from "../claude/pages.ts";
import type { Attachment } from "../claude/queue.ts";
import { draftMessage } from "../claude/state.ts";
import type { Answer } from "../claude/requests.ts";
import type { Desk } from "../desk.ts";
import {
  ModelSchema,
  SearchHitSchema,
  Priority,
  SessionSummarySchema,
  type AnswerRequest,
  type Claude,
  type Image,
} from "../gen/desk/v1/claude_pb.js";
import type { Images } from "../host/images.ts";
import { RefusedError } from "../refused.ts";

const mediaTypeOf = (image: Image): ImageMediaType => {
  const mediaType = asImageMediaType(image.mediaType);
  if (mediaType === undefined) {
    throw new RefusedError("invalid", `Images must be JPEG, PNG, GIF or WebP, not ${image.mediaType}`);
  }
  return mediaType;
};

const goneImage = (): RefusedError => new RefusedError("notFound", "That image is no longer kept");

const keptOf = (images: Images, image: Image): Attachment => {
  const mediaType = mediaTypeOf(image);
  if (image.data.length > 0) {
    return images.put(mediaType, image.data);
  }
  if (!images.kept(image.key)) {
    throw goneImage();
  }
  return { mediaType, file: image.key };
};

const outgoingOf = (images: Images, image: Image): OutgoingImage => {
  const mediaType = mediaTypeOf(image);
  if (image.data.length > 0) {
    return { mediaType, data: image.data };
  }
  const data = images.bytes({ mediaType, file: image.key });
  if (data.length === 0) {
    throw goneImage();
  }
  return { mediaType, data };
};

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
      .send(
        request.text,
        request.images.map((image) => outgoingOf(images, image)),
        request.priority === Priority.NOW,
      ),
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
    await desk.setModel(request.tabId, request.model);
    return {};
  },
  setEffort: async (request) => {
    await desk.session(request.tabId).setEffort(request.effort);
    return {};
  },
  listModels: async (request) => ({
    models: (await desk.listModels(request.tabId)).map((model) =>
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
    const draft = {
      text: request.draft?.text ?? "",
      images: (request.draft?.images ?? []).map((image) => keptOf(images, image)),
    };
    desk.session(request.tabId).saveDraft(draft);
    return { draft: draftMessage(draft) };
  },
  saveFile: async (requests) => ({ path: await desk.saveFile(requests) }),
  savePaste: async (request) => ({ path: await desk.savePaste(request.text) }),
  history: async (request) => {
    const session = desk.session(request.tabId);
    await session.history();
    const items = session.items();
    const page = request.paged ? pageOf(items, request.before, request.brief) : { items, earlier: false };
    if (page === undefined) {
      throw new RefusedError("notFound", "The conversation has changed");
    }
    return { items: [...page.items], earlier: page.earlier, state: session.state(), sequence: desk.sequence() };
  },
  rewind: async (request) => {
    await desk.session(request.tabId).rewind(request.itemId);
    return {};
  },
  readItem: (request) => {
    const item = desk.session(request.tabId).items().find((each) => each.id === request.itemId);
    if (item === undefined) {
      throw new RefusedError("notFound", "No such item");
    }
    return { item };
  },
  readImage: async (request) => {
    const data = await images.read(request.key);
    if (data === undefined || data.length === 0) {
      throw goneImage();
    }
    return { image: { mediaType: "", data, key: request.key } };
  },
  readRunOutput: (request) => desk.session(request.tabId).readRunOutput(request.runId),
  stopRun: async (request) => {
    await desk.session(request.tabId).stopRun(request.runId);
    return {};
  },
  search: async (request) => ({
    hits: (await desk.searchConversations(request.query)).map((hit) =>
      create(SearchHitSchema, {
        tabId: hit.tabId,
        itemId: hit.itemId,
        snippet: hit.snippet,
        ...(hit.at === undefined ? {} : { at: hit.at }),
        owner: hit.owner,
      }),
    ),
  }),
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
