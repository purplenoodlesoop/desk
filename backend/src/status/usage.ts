import type { SDKControlGetUsageResponse, SDKRateLimitInfo } from "@anthropic-ai/claude-agent-sdk";
import { epochToDate, judgeRateLimit } from "../gate/limit.ts";

export type LimitLevel = "allowed" | "warning" | "reached";

export type UsageWindow = {
  readonly kind: string;
  readonly label: string;
  readonly utilization: number;
  readonly resetsAt: Date | undefined;
  readonly level: LimitLevel;
};

export type Stop =
  | { readonly kind: "none" }
  | { readonly kind: "until"; readonly until: Date }
  | { readonly kind: "unknownEnd" };

export type Usage = {
  readonly windows: ReadonlyMap<string, UsageWindow>;
  readonly stop: Stop;
};

export const emptyUsage: Usage = { windows: new Map(), stop: { kind: "none" } };

const labels: Readonly<Record<string, string>> = {
  five_hour: "5-hour limit",
  seven_day: "Weekly limit",
  seven_day_opus: "Weekly Opus limit",
  seven_day_sonnet: "Weekly Sonnet limit",
  seven_day_oauth_apps: "Weekly apps limit",
  seven_day_overage_included: "Weekly included limit",
  overage: "Extra usage",
};

const labelOf = (kind: string): string => labels[kind] ?? kind.replaceAll("_", " ");

const levelOf = (status: string): LimitLevel => {
  switch (status) {
    case "allowed": {
      return "allowed";
    }
    case "allowed_warning": {
      return "warning";
    }
    default: {
      return "reached";
    }
  }
};

const laterStop = (current: Stop, until: Date | undefined): Stop => {
  if (until === undefined || current.kind === "unknownEnd") {
    return { kind: "unknownEnd" };
  }
  if (current.kind === "until" && current.until.getTime() >= until.getTime()) {
    return current;
  }
  return { kind: "until", until };
};

export const applyRateLimit = (usage: Usage, info: SDKRateLimitInfo): Usage => {
  const kind = info.rateLimitType ?? "unknown";
  const previous = usage.windows.get(kind);
  const window: UsageWindow = {
    kind,
    label: labelOf(kind),
    utilization: info.utilization ?? previous?.utilization ?? 0,
    resetsAt: info.resetsAt === undefined ? previous?.resetsAt : epochToDate(info.resetsAt),
    level: levelOf(info.status),
  };
  const verdict = judgeRateLimit(info);
  return {
    windows: new Map([...usage.windows, [kind, window]]),
    stop: verdict.kind === "stop" ? laterStop(usage.stop, verdict.until) : usage.stop,
  };
};

type Reported = { readonly utilization: number | null; readonly resets_at: string | null };

const fromReport = (kind: string, label: string, reported: Reported, previous: UsageWindow | undefined): UsageWindow => {
  const utilization = reported.utilization === null ? (previous?.utilization ?? 0) : reported.utilization / 100;
  return {
    kind,
    label,
    utilization,
    resetsAt: reported.resets_at === null ? previous?.resetsAt : new Date(reported.resets_at),
    level: utilization >= 1 ? "reached" : (previous?.level ?? "allowed"),
  };
};

export const applyUsageReport = (usage: Usage, report: SDKControlGetUsageResponse): Usage => {
  const limits = report.rate_limits;
  if (limits === null) {
    return usage;
  }
  const named = (["five_hour", "seven_day", "seven_day_oauth_apps", "seven_day_opus", "seven_day_sonnet"] as const).flatMap(
    (kind) => {
      const reported = limits[kind];
      return reported === undefined || reported === null ? [] : [{ kind, label: labelOf(kind), reported }];
    },
  );
  const scoped = (limits.model_scoped ?? []).map((reported) => ({
    kind: `model:${reported.display_name}`,
    label: `Weekly ${reported.display_name} limit`,
    reported,
  }));
  const updated = [...named, ...scoped].map(
    ({ kind, label, reported }) => [kind, fromReport(kind, label, reported, usage.windows.get(kind))] as const,
  );
  return { ...usage, windows: new Map([...usage.windows, ...updated]) };
};

export const sendsStopped = (usage: Usage, now: Date): Stop => {
  switch (usage.stop.kind) {
    case "none":
    case "unknownEnd": {
      return usage.stop;
    }
    case "until": {
      return usage.stop.until.getTime() > now.getTime() ? usage.stop : { kind: "none" };
    }
  }
};

export const lift = (usage: Usage, now: Date): Usage => ({ ...usage, stop: sendsStopped(usage, now) });
