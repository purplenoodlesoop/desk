import { create } from "@bufbuild/protobuf";
import { ItemSchema, ToolCallSchema, type Item } from "../gen/desk/v1/claude_pb.js";

/** What a page of a conversation holds at least, unless the conversation ends
    first: enough to fill any screen, or enough to carry. */
const pageItems = 60;
const pageBytes = 256 * 1024;

/** A tool call's input and result beyond this are left out of a brief page:
    they are folded shut on screen, and most of a long conversation's size. */
const insideBytes = 1024;

const isTop = (item: Item): boolean => item.parentToolUseId === "";

const opensTurn = (item: Item): boolean => item.content.case === "userText" && isTop(item);

const weigh = (item: Item): number => {
  const { content } = item;
  switch (content.case) {
    case "toolCall": {
      const call = content.value;
      return 64 + call.summary.length + call.inputJson.length + call.result.length + call.diff.length;
    }
    case "userText":
    case "assistantText":
    case "thinking":
    case "compaction":
    case "notice":
    case "interrupted": {
      return 64 + content.value.length;
    }
    case "claudeNotice": {
      return 64 + content.value.summary.length + content.value.text.length;
    }
    case "plan":
    case "permission":
    case "question":
    case "workedMs":
    case undefined: {
      return 256;
    }
  }
};

export const briefly = (item: Item): Item => {
  if (item.content.case !== "toolCall") {
    return item;
  }
  const call = item.content.value;
  if (call.inputJson.length + call.result.length <= insideBytes) {
    return item;
  }
  return create(ItemSchema, {
    ...item,
    content: { case: "toolCall", value: create(ToolCallSchema, { ...call, inputJson: "", result: "", trimmed: true }) },
  });
};

export type Page = { readonly items: readonly Item[]; readonly earlier: boolean };

/**
 * The last turns of a conversation, or the last ones before the item [before]:
 * whole turns, so a page never starts in the middle of one, and as few as fill
 * a page. Undefined when [before] is not in the conversation (any more).
 */
export const pageOf = (items: readonly Item[], before: string, brief: boolean): Page | undefined => {
  const end = before === "" ? items.length : items.findIndex((item) => item.id === before);
  if (end < 0) {
    return undefined;
  }
  const page: Item[] = [];
  const held = { top: 0, bytes: 0 };
  let start = end;
  while (start > 0) {
    start -= 1;
    const item = items[start];
    if (item === undefined) {
      break;
    }
    const sent = brief ? briefly(item) : item;
    page.push(sent);
    held.top += isTop(item) ? 1 : 0;
    held.bytes += weigh(sent);
    if (opensTurn(item) && (held.top >= pageItems || held.bytes >= pageBytes)) {
      break;
    }
  }
  return { items: page.toReversed(), earlier: start > 0 };
};
