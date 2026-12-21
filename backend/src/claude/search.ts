import type { Item } from "../gen/desk/v1/claude_pb.js";

export type Hit = {
  readonly tabId: string;
  readonly itemId: string;
  readonly snippet: string;
  readonly at: Item["at"];
  readonly owner: boolean;
};

export type Searched = { readonly tabId: string; readonly items: readonly Item[] };

const around = 60;

const perTab = 5;

const limit = 24;

const spoken = (item: Item): { readonly text: string; readonly owner: boolean } | undefined => {
  if (item.parentToolUseId !== "") {
    return undefined;
  }
  const { content } = item;
  if (content.case === "userText") {
    return { text: content.value, owner: true };
  }
  return content.case === "assistantText" ? { text: content.value, owner: false } : undefined;
};

/** The words around the match at [at], on one line, marked where cut. */
export const snippetOf = (text: string, at: number, length: number): string => {
  const start = Math.max(0, at - around);
  const end = Math.min(text.length, at + length + around);
  const line = text.slice(start, end).replaceAll(/\s+/gu, " ").trim();
  return `${start > 0 ? "…" : ""}${line}${end < text.length ? "…" : ""}`;
};

/**
 * Where [query] appears in the conversations: the owner's messages and the
 * replies, never what tools or subagents said. Newest first, a few per tab so
 * one long conversation cannot crowd out the rest.
 */
export const search = (query: string, conversations: readonly Searched[]): readonly Hit[] => {
  const wanted = query.trim().toLowerCase();
  if (wanted.length === 0) {
    return [];
  }
  return conversations
    .flatMap(({ tabId, items }) =>
      items
        .flatMap((item) => {
          const said = spoken(item);
          const at = said?.text.toLowerCase().indexOf(wanted) ?? -1;
          return said === undefined || at < 0
            ? []
            : [{ tabId, itemId: item.id, snippet: snippetOf(said.text, at, wanted.length), at: item.at, owner: said.owner }];
        })
        .toReversed()
        .slice(0, perTab),
    )
    .toSorted((a, b) => Number((b.at?.seconds ?? 0n) - (a.at?.seconds ?? 0n)))
    .slice(0, limit);
};
