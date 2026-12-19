import { DomUtils, parseDocument } from "htmlparser2";
import { z } from "zod";

export type Notice = { readonly key: string | undefined; readonly summary: string; readonly text: string };

export type Voice =
  | { readonly kind: "owner" }
  | ({ readonly kind: "notice" } & Notice)
  | { readonly kind: "compaction" }
  | { readonly kind: "hidden" };

export type Describe = (toolUseId: string) => string | undefined;

const origin = z.looseObject({
  kind: z.string(),
  runId: z.string().optional(),
  body: z.string().optional(),
  handback: z.boolean().optional(),
  handbackReportText: z.string().optional(),
});

type Origin = z.infer<typeof origin>;

const marks = z.looseObject({
  origin: z.unknown().optional(),
  is_meta: z.unknown().optional(),
  isMeta: z.unknown().optional(),
  isCompactSummary: z.unknown().optional(),
  isSynthetic: z.unknown().optional(),
});

const firstLine = (text: string): string =>
  text
    .split("\n")
    .map((line) => line.trim())
    .find((line) => line !== "") ?? "";

const runKey = (runId: string | undefined): string | undefined => (runId === undefined || runId === "" ? undefined : `task:${runId}`);

const taskSummary = (text: string): string => {
  const document = parseDocument(text, { xmlMode: true });
  const summary = DomUtils.findOne((element) => element.name === "summary", document.children, true);
  return firstLine(summary === null ? DomUtils.textContent(document) : DomUtils.textContent(summary));
};

const describedOr = (describe: Describe, toolUseId: string | undefined, fallback: string): string => {
  const described = toolUseId === undefined ? undefined : describe(toolUseId);
  return described === undefined || described === "" ? fallback : described;
};

const fromOrigin = (source: Origin, text: string): Notice => {
  switch (source.kind) {
    case "task-notification": {
      return { key: runKey(source.runId), summary: taskSummary(text), text };
    }
    case "peer": {
      const said = source.handback === true ? (source.handbackReportText ?? source.body ?? text) : (source.body ?? text);
      return { key: undefined, summary: firstLine(said), text: said };
    }
    default: {
      const said = source.body ?? text;
      return { key: undefined, summary: firstLine(said), text: said };
    }
  }
};

export const voiceOf = (message: unknown, text: string): Voice => {
  const parsed = marks.safeParse(message);
  const found = parsed.success ? parsed.data : undefined;
  const sourced = origin.safeParse(found?.origin);
  const source = sourced.success ? sourced.data : undefined;
  if (found?.isCompactSummary === true) {
    return { kind: "compaction" };
  }
  if (source !== undefined && source.kind !== "human") {
    return { kind: "notice", ...fromOrigin(source, text) };
  }
  const meta = [found?.is_meta, found?.isMeta, found?.isSynthetic].some((flag) => flag === true);
  return meta ? { kind: "hidden" } : { kind: "owner" };
};

const notification = z.looseObject({
  run_id: z.string().optional(),
  tool_use_id: z.string().optional(),
  summary: z.string(),
  summary_is_report: z.boolean().optional(),
  skip_transcript: z.boolean().optional(),
});

/* An agent that hands its report back says so in its notification; the
   report itself arrives as the hand-back, shown on its own. */
const handedBack = /^\s*This agent's report was delivered to you as a message from /u;

export const notificationNotice = (message: unknown, describe: Describe): Notice | undefined => {
  const parsed = notification.safeParse(message);
  if (!parsed.success || parsed.data.skip_transcript === true || handedBack.test(parsed.data.summary)) {
    return undefined;
  }
  const { run_id: runId, tool_use_id: toolUseId, summary, summary_is_report: isReport } = parsed.data;
  return isReport === true
    ? { key: runKey(runId), summary: describedOr(describe, toolUseId, firstLine(summary)), text: summary }
    : { key: runKey(runId), summary: firstLine(summary), text: summary };
};
