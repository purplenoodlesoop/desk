export type Phase = "starting" | "requesting" | "thinking" | "responding" | "tool" | "compacting" | "retrying";

export type RunningTool = {
  readonly id: string;
  readonly name: string;
  readonly summary: string;
  readonly startedAt: Date;
};

export type Retry = {
  readonly attempt: number;
  readonly maxAttempts: number;
  readonly nextAt: Date;
  readonly error: string;
  readonly httpStatus: number;
};

export type Liveness = {
  readonly turnStartedAt: Date;
  readonly phase: Phase;
  readonly phaseStartedAt: Date;
  readonly tools: readonly RunningTool[];
  readonly streamingTool: string;
  readonly finishedTokens: number;
  readonly messageTokens: number;
  readonly streamedChars: number;
  readonly thinkingEstimate: number;
  readonly thinkingCarried: number;
  readonly thinking: string;
  readonly thought: string;
  readonly retry: Retry | undefined;
};

export type Block = "thinking" | "text" | "tool_use" | "other";

const thinkingKept = 4000;
const thoughtLength = 160;
const charsPerToken = 4;

export const begin = (now: Date): Liveness => ({
  turnStartedAt: now,
  phase: "starting",
  phaseStartedAt: now,
  tools: [],
  streamingTool: "",
  finishedTokens: 0,
  messageTokens: 0,
  streamedChars: 0,
  thinkingEstimate: 0,
  thinkingCarried: 0,
  thinking: "",
  thought: "",
  retry: undefined,
});

const enter = (live: Liveness, phase: Phase, now: Date): Liveness =>
  live.phase === phase ? live : { ...live, phase, phaseStartedAt: now };

const settle = (live: Liveness, now: Date): Liveness => enter(live, live.tools.length > 0 ? "tool" : "requesting", now);

const lastThought = (thinking: string): string => {
  const lines = thinking
    .split("\n")
    .map((line) => line.trim())
    .filter((line) => line !== "");
  const last = (lines.at(-1) ?? "").replaceAll(/[*_`#]/gu, "");
  return last.length > thoughtLength ? `${last.slice(0, thoughtLength - 1)}…` : last;
};

const messageEstimate = (live: Liveness): number =>
  Math.max(
    live.messageTokens,
    Math.round(live.streamedChars / charsPerToken) + live.thinkingCarried + live.thinkingEstimate,
  );

export const tokens = (live: Liveness): number => live.finishedTokens + messageEstimate(live);

export const requesting = (live: Liveness, now: Date): Liveness =>
  live.phase === "compacting" || live.phase === "retrying" ? live : settle(live, now);

export const messageStarted = (live: Liveness, now: Date): Liveness =>
  settle(
    {
      ...live,
      finishedTokens: tokens(live),
      messageTokens: 0,
      streamedChars: 0,
      thinkingEstimate: 0,
      thinkingCarried: 0,
      streamingTool: "",
      retry: undefined,
    },
    now,
  );

export const blockStarted = (live: Liveness, block: Block, tool: string, now: Date): Liveness => {
  switch (block) {
    case "thinking": {
      return {
        ...enter(live, "thinking", now),
        thinking: "",
        thinkingCarried: live.thinkingCarried + live.thinkingEstimate,
        thinkingEstimate: 0,
      };
    }
    case "text": {
      return enter(live, "responding", now);
    }
    case "tool_use": {
      return { ...live, phase: "tool", phaseStartedAt: now, streamingTool: tool };
    }
    case "other": {
      return live;
    }
  }
};

export const streamed = (live: Liveness, chars: number): Liveness => ({ ...live, streamedChars: live.streamedChars + chars });

export const thinkingDelta = (live: Liveness, text: string): Liveness => {
  const thinking = (live.thinking + text).slice(-thinkingKept);
  const thought = lastThought(thinking);
  const next = streamed(live, text.length);
  return thought === "" ? { ...next, thinking } : { ...next, thinking, thought };
};

export const thinkingTokens = (live: Liveness, estimated: number): Liveness => ({
  ...live,
  thinkingEstimate: Math.max(live.thinkingEstimate, estimated),
});

export const outputTokens = (live: Liveness, count: number): Liveness => ({ ...live, messageTokens: count });

export const toolsCalled = (
  live: Liveness,
  calls: readonly { readonly id: string; readonly name: string; readonly summary: string }[],
  now: Date,
): Liveness => {
  const known = new Set(live.tools.map((tool) => tool.id));
  const fresh = calls.filter((call) => !known.has(call.id)).map((call) => ({ ...call, startedAt: now }));
  if (fresh.length === 0) {
    return live;
  }
  return { ...enter(live, "tool", now), tools: [...live.tools, ...fresh], streamingTool: "" };
};

export const toolsReturned = (live: Liveness, ids: readonly string[], now: Date): Liveness => {
  const done = new Set(ids);
  const tools = live.tools.filter((tool) => !done.has(tool.id));
  return tools.length === live.tools.length ? live : settle({ ...live, tools, streamingTool: "" }, now);
};

export const compacting = (live: Liveness, now: Date): Liveness => enter(live, "compacting", now);

export const compacted = (live: Liveness, now: Date): Liveness => (live.phase === "compacting" ? settle(live, now) : live);

export const retrying = (live: Liveness, retry: Retry, now: Date): Liveness => ({ ...enter(live, "retrying", now), retry });

export type ShownTool = { readonly name: string; readonly summary: string; readonly startedAt: Date | undefined };

export const shownTool = (live: Liveness): ShownTool => {
  if (live.streamingTool !== "") {
    return { name: live.streamingTool, summary: "", startedAt: live.phaseStartedAt };
  }
  const last = live.tools.at(-1);
  return last === undefined
    ? { name: "", summary: "", startedAt: undefined }
    : { name: last.name, summary: last.summary, startedAt: last.startedAt };
};
