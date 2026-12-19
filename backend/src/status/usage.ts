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

/* Reported reset times of one and the same window differ by seconds. */
const resetJitterMs = 60_000;

/*
 * What was known of a window, as long as it is still the same one. Claude Code
 * often leaves the percentage out, and then the last one known stands; once the
 * window has reset, or a later reset is reported, it says nothing any more.
 */
const sameWindow = (previous: UsageWindow | undefined, resetsAt: Date | undefined, now: Date): UsageWindow | undefined => {
  if (previous?.resetsAt === undefined) {
    return previous;
  }
  const over = previous.resetsAt.getTime() <= now.getTime();
  const replaced = resetsAt !== undefined && resetsAt.getTime() > previous.resetsAt.getTime() + resetJitterMs;
  return over || replaced ? undefined : previous;
};

/* A window as it stands now: unused, with no reset known, once its reset has passed. */
const settled = (window: UsageWindow, now: Date): UsageWindow =>
  sameWindow(window, undefined, now) ?? { ...window, utilization: 0, resetsAt: undefined, level: "allowed" };

export const applyRateLimit = (usage: Usage, info: SDKRateLimitInfo, now: Date): Usage => {
  const kind = info.rateLimitType ?? "unknown";
  const resetsAt = info.resetsAt === undefined ? undefined : epochToDate(info.resetsAt);
  const previous = sameWindow(usage.windows.get(kind), resetsAt, now);
  const window: UsageWindow = {
    kind,
    label: labelOf(kind),
    utilization: info.utilization ?? previous?.utilization ?? 0,
    resetsAt: resetsAt ?? previous?.resetsAt,
    level: levelOf(info.status),
  };
  const verdict = judgeRateLimit(info);
  return {
    windows: new Map([...usage.windows, [kind, settled(window, now)]]),
    stop: verdict.kind === "stop" ? laterStop(usage.stop, verdict.until) : usage.stop,
  };
};

type Reported = { readonly utilization: number | null; readonly resets_at: string | null };

const fromReport = (kind: string, label: string, reported: Reported, known: UsageWindow | undefined, now: Date): UsageWindow => {
  const resetsAt = reported.resets_at === null ? undefined : new Date(reported.resets_at);
  const previous = sameWindow(known, resetsAt, now);
  const utilization = reported.utilization === null ? (previous?.utilization ?? 0) : reported.utilization / 100;
  const window: UsageWindow = {
    kind,
    label,
    utilization,
    resetsAt: resetsAt ?? previous?.resetsAt,
    level: utilization >= 1 ? "reached" : (previous?.level ?? "allowed"),
  };
  return settled(window, now);
};

export const applyUsageReport = (usage: Usage, report: SDKControlGetUsageResponse, now: Date): Usage => {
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
    ({ kind, label, reported }) => [kind, fromReport(kind, label, reported, usage.windows.get(kind), now)] as const,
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

/** Lets go of what has ended by now: the stop on sends, and the use of every window that has reset. */
export const lift = (usage: Usage, now: Date): Usage => ({
  windows: new Map([...usage.windows].map(([kind, window]) => [kind, settled(window, now)])),
  stop: sendsStopped(usage, now),
});

/** When the next window resets or the stop on sends ends. */
export const nextLift = (usage: Usage): Date | undefined =>
  [
    ...[...usage.windows.values()].flatMap((window) => (window.resetsAt === undefined ? [] : [window.resetsAt])),
    ...(usage.stop.kind === "until" ? [usage.stop.until] : []),
  ]
    .toSorted((a, b) => a.getTime() - b.getTime())
    .at(0);
