import { create } from "@bufbuild/protobuf";
import type { ContentBlock, ToolCall as AcpToolCall, ToolCallContent, ToolCallUpdate, ToolKind } from "@agentclientprotocol/sdk";
import { ToolCallSchema, type ToolCall } from "../gen/desk/v1/claude_pb.js";

const maxText = 256 * 1024;

const clip = (text: string): string => (text.length > maxText ? `${text.slice(0, maxText)}\n…` : text);

const json = (value: unknown): string => {
  try {
    return value === undefined || value === null ? "" : clip(JSON.stringify(value, null, 2));
  } catch {
    return "";
  }
};

const kindNames: Readonly<Record<ToolKind, string>> = {
  read: "Read",
  edit: "Edit",
  delete: "Delete",
  move: "Move",
  search: "Search",
  execute: "Run",
  think: "Think",
  fetch: "Fetch",
  switch_mode: "Mode",
  other: "Tool",
};

export const textOfBlock = (block: ContentBlock): string => {
  switch (block.type) {
    case "text": {
      return block.text;
    }
    case "resource_link": {
      return block.uri;
    }
    case "resource": {
      return "text" in block.resource ? block.resource.text : block.resource.uri;
    }
    case "image":
    case "audio": {
      return "";
    }
  }
};

const lines = (prefix: string, text: string): readonly string[] =>
  text === "" ? [] : text.replace(/\n$/u, "").split("\n").map((line) => `${prefix}${line}`);

const diffOf = (content: readonly ToolCallContent[]): string =>
  content
    .flatMap((part) =>
      part.type === "diff"
        ? [[`--- ${part.path}`, `+++ ${part.path}`, "@@", ...lines("-", part.oldText ?? ""), ...lines("+", part.newText)].join("\n")]
        : [],
    )
    .join("\n");

const resultOf = (content: readonly ToolCallContent[], rawOutput: unknown): string => {
  const text = content
    .flatMap((part) => (part.type === "content" ? [textOfBlock(part.content)] : []))
    .filter((each) => each !== "")
    .join("\n");
  if (text !== "") {
    return clip(text);
  }
  return typeof rawOutput === "string" ? clip(rawOutput) : json(rawOutput);
};

export const isSettled = (status: string | null | undefined): boolean => status === "completed" || status === "failed";

export const toolCallOf = (existing: ToolCall | undefined, update: AcpToolCall | ToolCallUpdate): ToolCall => {
  const content = update.content ?? undefined;
  const status = update.status ?? undefined;
  const name = update.name ?? undefined;
  const kind = update.kind ?? undefined;
  const diff = content === undefined ? "" : diffOf(content);
  const settled = status === undefined ? (existing?.done ?? false) : isSettled(status);
  return create(ToolCallSchema, {
    toolUseId: update.toolCallId,
    name: name ?? (kind === undefined ? (existing?.name ?? "Tool") : kindNames[kind]),
    summary: update.title ?? existing?.summary ?? "",
    inputJson: update.rawInput === undefined ? (existing?.inputJson ?? "") : json(update.rawInput),
    result: content === undefined && update.rawOutput === undefined ? (existing?.result ?? "") : resultOf(content ?? [], update.rawOutput),
    isError: status === undefined ? (existing?.isError ?? false) : status === "failed",
    done: settled,
    diff: diff === "" ? (existing?.diff ?? "") : diff,
  });
};
