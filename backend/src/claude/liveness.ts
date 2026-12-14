export type Phase = "starting" | "thinking" | "responding" | "tool" | "compacting";

export type Liveness = {
  readonly turnStartedAt: Date;
  readonly phase: Phase;
  readonly phaseStartedAt: Date;
  readonly tool: string;
  readonly toolSummary: string;
  readonly finishedTokens: number;
  readonly messageTokens: number;
  readonly thinking: string;
  readonly thought: string;
  readonly subagents: ReadonlySet<string>;
};

export type Block = "thinking" | "text" | "tool_use" | "other";

const thinkingKept = 4000;
const thoughtLength = 160;

const subagentTools: ReadonlySet<string> = new Set(["Task", "Agent"]);

export const begin = (now: Date): Liveness => ({
  turnStartedAt: now,
  phase: "starting",
  phaseStartedAt: now,
  tool: "",
  toolSummary: "",
  finishedTokens: 0,
  messageTokens: 0,
  thinking: "",
  thought: "",
  subagents: new Set(),
});

const enter = (live: Liveness, phase: Phase, now: Date): Liveness =>
  live.phase === phase ? live : { ...live, phase, phaseStartedAt: now };

const lastThought = (thinking: string): string => {
  const lines = thinking
    .split("\n")
    .map((line) => line.trim())
    .filter((line) => line !== "");
  const last = (lines.at(-1) ?? "").replaceAll(/[*_`#]/gu, "");
  return last.length > thoughtLength ? `${last.slice(0, thoughtLength - 1)}…` : last;
};

export const messageStarted = (live: Liveness): Liveness => ({
  ...live,
  finishedTokens: live.finishedTokens + live.messageTokens,
  messageTokens: 0,
});

export const blockStarted = (live: Liveness, block: Block, tool: string, now: Date): Liveness => {
  switch (block) {
    case "thinking": {
      return { ...enter(live, "thinking", now), thinking: "" };
    }
    case "text": {
      return enter(live, "responding", now);
    }
    case "tool_use": {
      return { ...enter(live, "tool", now), tool, toolSummary: "" };
    }
    case "other": {
      return live;
    }
  }
};

export const thinkingDelta = (live: Liveness, text: string): Liveness => {
  const thinking = (live.thinking + text).slice(-thinkingKept);
  const thought = lastThought(thinking);
  return thought === "" ? { ...live, thinking } : { ...live, thinking, thought };
};

export const outputTokens = (live: Liveness, tokens: number): Liveness => ({ ...live, messageTokens: tokens });

export const toolsCalled = (
  live: Liveness,
  calls: readonly { readonly id: string; readonly name: string; readonly summary: string }[],
  now: Date,
): Liveness => {
  const last = calls.at(-1);
  if (last === undefined) {
    return live;
  }
  const started = calls.filter((call) => subagentTools.has(call.name)).map((call) => call.id);
  return {
    ...enter(live, "tool", now),
    tool: last.name,
    toolSummary: last.summary,
    subagents: new Set([...live.subagents, ...started]),
  };
};

export const toolsReturned = (live: Liveness, ids: readonly string[], now: Date): Liveness => {
  if (ids.length === 0) {
    return live;
  }
  const done = new Set(ids);
  return {
    ...enter(live, "thinking", now),
    subagents: new Set([...live.subagents].filter((id) => !done.has(id))),
  };
};

export const compacting = (live: Liveness, now: Date): Liveness => enter(live, "compacting", now);

export const tokens = (live: Liveness): number => live.finishedTokens + live.messageTokens;
