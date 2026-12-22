import { create } from "@bufbuild/protobuf";
import { timestampFromDate } from "@bufbuild/protobuf/wkt";
import type { SessionMessage } from "@anthropic-ai/claude-agent-sdk";
import { z } from "zod";
import { AgentUsageSchema, ClaudeNoticeSchema, ItemSchema, ToolCallSchema, type Item, type ToolCall } from "../gen/desk/v1/claude_pb.js";
import { apiMessageOf, blocksOf, field, patchOf, resultText, type ApiMessage, type Block } from "./blocks.ts";
import { editsFiles, inputDiff, patchDiff, summarize } from "./describe.ts";
import { agentTools, agentUsageOf } from "./results.ts";
import { onToolCall, onToolResult, type Tasks } from "./tasks.ts";
import { voiceOf, type Notice } from "./voice.ts";

export type ItemContent = Item["content"];

export type Transcript = {
  readonly items: () => readonly Item[];
  readonly get: (id: string) => Item | undefined;
  readonly put: (id: string, parent: string, content: ItemContent, at: Date, images?: readonly string[]) => Item;
  readonly input: (toolUseId: string) => unknown;
  readonly assistant: (message: ApiMessage, parent: string, at: Date) => readonly Item[];
  readonly user: (uuid: string, message: ApiMessage, parent: string, structured: unknown, at: Date, marks?: unknown) => readonly Item[];
  readonly notice: (id: string, parent: string, notice: Notice, at: Date) => Item;
  readonly worked: (id: string, ms: number, at: Date) => Item;
  readonly describe: (toolUseId: string) => string | undefined;
  readonly streamStart: (messageId: string, index: number, parent: string, at: Date) => Item;
  /** Puts back items kept from before, in their order. */
  readonly restore: (items: readonly Item[]) => void;
  readonly loadHistory: (messages: readonly SessionMessage[], at: Date) => void;
  readonly tasks: () => Tasks;
  readonly prompts: () => readonly string[];
  readonly reset: () => void;
};

const maxText = 256 * 1024;

const clipText = (text: string): string => (text.length > maxText ? `${text.slice(0, maxText)}\n…` : text);

const json = (value: unknown): string => {
  try {
    return value === undefined ? "" : clipText(JSON.stringify(value, null, 2));
  } catch {
    return "";
  }
};

const stamped = z.looseObject({ timestamp: z.iso.datetime({ offset: true }) });

const stampOf = (message: unknown, fallback: Date): Date => {
  const parsed = stamped.safeParse(message);
  return parsed.success ? new Date(parsed.data.timestamp) : fallback;
};

export const blockItemId = (messageId: string, index: number): string => `${messageId}#${index}`;

export type KeepImage = (mediaType: string, data: Uint8Array) => string;

const imageKeys = (blocks: readonly Block[], keep: KeepImage): readonly string[] =>
  blocks.flatMap((block) =>
    block.type === "image" && block.source?.type === "base64" && block.source.data !== undefined
      ? [keep(block.source.media_type ?? "", Buffer.from(block.source.data, "base64"))]
      : [],
  );

const spokenText = (blocks: readonly Block[]): string => blocks.flatMap((block) => (block.type === "text" ? [block.text] : [])).join("\n");

/** Whether a user message opens a turn: the owner's prompt or a notice Claude Code answers. */
const opensTurn = (message: ApiMessage, parent: string, marks: unknown): boolean => {
  const blocks = blocksOf(message.content);
  const text = spokenText(blocks);
  if (parent !== "" || (text === "" && !blocks.some((block) => block.type === "image"))) {
    return false;
  }
  const kind = voiceOf(marks, text).kind;
  return kind === "owner" || kind === "notice";
};

export const createTranscript = (keep: KeepImage, changed: (id: string) => void = () => undefined): Transcript => {
  const state = {
    order: [] as string[],
    byId: new Map<string, Item>(),
    blockCounts: new Map<string, number>(),
    toolInputs: new Map<string, { readonly name: string; readonly input: unknown }>(),
    tasks: [] as Tasks,
  };

  const put = (id: string, parent: string, content: ItemContent, at: Date, images: readonly string[] = []): Item => {
    const existing = state.byId.get(id);
    const keys = images.length === 0 ? (existing?.userImageKeys ?? []) : images;
    const item = create(ItemSchema, {
      id,
      parentToolUseId: parent,
      at: existing?.at ?? timestampFromDate(at),
      content,
      userImageCount: keys.length,
      userImageKeys: [...keys],
    });
    if (existing === undefined) {
      state.order.push(id);
    }
    state.byId.set(id, item);
    changed(id);
    return item;
  };

  const nextBlockIndex = (messageId: string): number => {
    const index = state.blockCounts.get(messageId) ?? 0;
    state.blockCounts.set(messageId, index + 1);
    return index;
  };

  const assistantBlock = (block: Block, id: string, parent: string, at: Date): Item | undefined => {
    switch (block.type) {
      case "text": {
        return put(id, parent, { case: "assistantText", value: block.text }, at);
      }
      case "thinking": {
        return block.thinking.trim() === "" ? undefined : put(id, parent, { case: "thinking", value: block.thinking }, at);
      }
      case "tool_use":
      case "server_tool_use":
      case "mcp_tool_use": {
        state.toolInputs.set(block.id, { name: block.name, input: block.input });
        state.tasks = onToolCall(state.tasks, block.name, block.input);
        const call = create(ToolCallSchema, {
          toolUseId: block.id,
          name: block.name,
          summary: summarize(block.input),
          inputJson: json(block.input),
          diff: editsFiles(block.name) ? inputDiff(block.name, block.input) : "",
        });
        return put(block.id, parent, { case: "toolCall", value: call }, at);
      }
      case "tool_result":
      case "image": {
        return undefined;
      }
    }
  };

  const assistant = (message: ApiMessage, parent: string, at: Date): readonly Item[] => {
    const messageId = message.id ?? crypto.randomUUID();
    return blocksOf(message.content).flatMap((block) => {
      const id = blockItemId(messageId, nextBlockIndex(messageId));
      const item = assistantBlock(block, id, parent, at);
      return item === undefined ? [] : [item];
    });
  };

  const toolResult = (block: Extract<Block, { type: "tool_result" }>, structured: unknown, at: Date): Item | undefined => {
    const existing = state.byId.get(block.tool_use_id);
    if (existing?.content.case !== "toolCall") {
      return undefined;
    }
    const call: ToolCall = existing.content.value;
    const origin = state.toolInputs.get(block.tool_use_id);
    state.tasks = onToolResult(state.tasks, call.name, origin?.input, structured);
    const patch = patchOf(structured);
    const result = clipText(resultText(block.content));
    const agent = agentTools.has(call.name) ? agentUsageOf(structured, result) : undefined;
    const updated = create(ToolCallSchema, {
      ...call,
      result,
      ...(agent === undefined ? {} : { agent: create(AgentUsageSchema, { ...agent, tokens: BigInt(agent.tokens), durationMs: BigInt(agent.durationMs) }) }),
      isError: block.is_error === true,
      done: true,
      diff:
        patch === undefined || patch.structuredPatch.length === 0
          ? call.diff
          : patchDiff(patch, origin === undefined ? "" : summarize(origin.input)),
    });
    return put(existing.id, existing.parentToolUseId, { case: "toolCall", value: updated }, at);
  };

  const describe = (toolUseId: string): string | undefined => field(state.toolInputs.get(toolUseId)?.input, "description");

  const notice = (id: string, parent: string, said: Notice, at: Date): Item =>
    put(
      said.key ?? id,
      parent,
      { case: "claudeNotice", value: create(ClaudeNoticeSchema, { summary: said.summary, text: said.text === said.summary ? "" : clipText(said.text) }) },
      at,
    );

  const spoken = (uuid: string, parent: string, text: string, images: readonly string[], at: Date, marks: unknown): readonly Item[] => {
    const voice = voiceOf(marks, text);
    switch (voice.kind) {
      case "owner": {
        return [put(uuid, parent, { case: "userText", value: text }, at, images)];
      }
      case "notice": {
        return [notice(uuid, parent, voice, at)];
      }
      case "compaction": {
        return [put(uuid, parent, { case: "compaction", value: "" }, at)];
      }
      case "hidden": {
        return [];
      }
    }
  };

  const worked = (id: string, ms: number, at: Date): Item => put(id, "", { case: "workedMs", value: BigInt(Math.round(ms)) }, at);

  const user = (uuid: string, message: ApiMessage, parent: string, structured: unknown, at: Date, marks?: unknown): readonly Item[] => {
    const blocks = blocksOf(message.content);
    const results = blocks.flatMap((block) => {
      if (block.type !== "tool_result") {
        return [];
      }
      const item = toolResult(block, structured, at);
      return item === undefined ? [] : [item];
    });
    const text = spokenText(blocks);
    const images = imageKeys(blocks, keep);
    return text === "" && images.length === 0 ? results : [...results, ...spoken(uuid, parent, text, images, at, marks)];
  };

  const streamStart = (messageId: string, index: number, parent: string, at: Date): Item =>
    put(blockItemId(messageId, index), parent, { case: "assistantText", value: "" }, at);

  /** Saved sessions keep no turn durations, so a turn in history worked from the message that opened it to the last reply in it. */
  const loadHistory = (messages: readonly SessionMessage[], at: Date): void => {
    let turn: { readonly id: string; readonly start: Date; last: Date } | undefined = undefined;
    const close = (): void => {
      if (turn !== undefined && turn.last > turn.start) {
        worked(`worked:${turn.id}`, turn.last.getTime() - turn.start.getTime(), turn.last);
      }
      turn = undefined;
    };
    for (const message of messages) {
      const api = apiMessageOf(message.message);
      if (api === undefined) {
        continue;
      }
      const parent = message.parent_tool_use_id ?? "";
      const when = stampOf(message, at);
      if (message.type === "assistant") {
        if (turn !== undefined && parent === "") {
          turn.last = when;
        }
        assistant(api, parent, when);
      } else if (message.type === "user") {
        if (opensTurn(api, parent, message)) {
          close();
          turn = { id: message.uuid, start: when, last: when };
        }
        user(message.uuid, api, parent, undefined, when, message);
      }
    }
    close();
  };

  const prompts = (): readonly string[] =>
    state.order
      .flatMap((id) => {
        const item = state.byId.get(id);
        return item?.content.case === "userText" && item.parentToolUseId === "" && item.content.value !== ""
          ? [item.content.value]
          : [];
      })
      .toReversed();

  const reset = (): void => {
    state.order = [];
    state.byId.clear();
    state.blockCounts.clear();
    state.toolInputs.clear();
    state.tasks = [];
  };

  return {
    items: () => state.order.flatMap((id) => state.byId.get(id) ?? []),
    get: (id) => state.byId.get(id),
    input: (toolUseId) => state.toolInputs.get(toolUseId)?.input,
    put,
    assistant,
    user,
    notice,
    worked,
    describe,
    streamStart,
    restore: (items) => {
      for (const item of items) {
        if (!state.byId.has(item.id)) {
          state.order.push(item.id);
        }
        state.byId.set(item.id, item);
      }
    },
    loadHistory,
    tasks: () => state.tasks,
    prompts,
    reset,
  };
};
