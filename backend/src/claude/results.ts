import { z } from "zod";

export type AgentUsage = {
  readonly toolUses: number;
  readonly tokens: number;
  readonly durationMs: number;
  readonly background: boolean;
};

export type Launched = { readonly taskId: string; readonly outputFile: string };

const agentResult = z.looseObject({
  status: z.string(),
  totalToolUseCount: z.number().optional(),
  totalTokens: z.number().optional(),
  totalDurationMs: z.number().optional(),
});

const shellResult = z.looseObject({ backgroundTaskId: z.string(), backgroundOutputPath: z.string().optional() });

const trailer = /<usage>([\s\S]*?)<\/usage>\s*$/u;

const counted = (body: string, names: readonly string[]): number => {
  const found = names
    .map((name) => new RegExp(`${name}:\\s*(\\d+)`, "u").exec(body)?.[1])
    .find((value) => value !== undefined);
  return found === undefined ? 0 : Number(found);
};

export const agentUsageOf = (structured: unknown, text: string): AgentUsage | undefined => {
  const parsed = agentResult.safeParse(structured);
  if (parsed.success) {
    return {
      toolUses: parsed.data.totalToolUseCount ?? 0,
      tokens: parsed.data.totalTokens ?? 0,
      durationMs: parsed.data.totalDurationMs ?? 0,
      background: parsed.data.status === "async_launched",
    };
  }
  const body = trailer.exec(text)?.[1];
  return body === undefined
    ? undefined
    : {
        toolUses: counted(body, ["tool_uses"]),
        tokens: counted(body, ["subagent_tokens", "total_tokens"]),
        durationMs: counted(body, ["duration_ms"]),
        background: false,
      };
};

export const launchedOf = (structured: unknown): Launched | undefined => {
  const parsed = shellResult.safeParse(structured);
  return parsed.success ? { taskId: parsed.data.backgroundTaskId, outputFile: parsed.data.backgroundOutputPath ?? "" } : undefined;
};

export const agentTools: ReadonlySet<string> = new Set(["Task", "Agent"]);
