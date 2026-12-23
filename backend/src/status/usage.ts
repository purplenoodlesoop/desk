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
  /** The windows that stop sends, each with when it resets, if that is known. */
  readonly stops: ReadonlyMap<string, Date | undefined>;
};

export const emptyUsage: Usage = { windows: new Map(), stops: new Map() };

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
    stops:
      verdict.kind === "stop"
        ? new Map([...usage.stops, [kind, verdict.until]])
        : new Map([...usage.stops].filter(([stopped]) => stopped !== kind)),
  };
};

type Reported = { readonly utilization: number | null; readonly resets_at: string | null };

/* A percentage reported under 100 ends a reached limit, even before its reset. */
const levelReported = (reported: number | null, utilization: number, previous: UsageWindow | undefined): LimitLevel => {
  if (utilization >= 1) {
    return "reached";
  }
  return previous === undefined || (previous.level === "reached" && reported !== null) ? "allowed" : previous.level;
};

const fromReport = (kind: string, label: string, reported: Reported, known: UsageWindow | undefined, now: Date): UsageWindow => {
  const resetsAt = reported.resets_at === null ? undefined : new Date(reported.resets_at);
  const previous = sameWindow(known, resetsAt, now);
  const utilization = reported.utilization === null ? (previous?.utilization ?? 0) : reported.utilization / 100;
  const window: UsageWindow = {
    kind,
    label,
    utilization,
    resetsAt: resetsAt ?? previous?.resetsAt,
    level: levelReported(reported.utilization, utilization, previous),
  };
  return settled(window, now);
};

const free = (percent: number | null): boolean => percent !== null && percent < 100;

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
  /*
   * Anthropic may reset a limit ahead of its time (the owner, 2026-12-23, was
   * held for four days at 0% used), so a stop ends as soon as its window is
   * reported under 100%. A stop whose window is not in the report ends when
   * every reported one is.
   */
  const used = new Map([...named, ...scoped].map(({ kind, reported }) => [kind, reported.utilization] as const));
  const allFree = used.size > 0 && [...used.values()].every(free);
  const over = (kind: string): boolean => {
    const utilization = used.get(kind);
    return utilization === undefined ? allFree : free(utilization);
  };
  return {
    windows: new Map([...usage.windows, ...updated]),
    stops: new Map([...usage.stops].filter(([kind]) => !over(kind))),
  };
};

const standing = (usage: Usage, now: Date): Usage["stops"] =>
  new Map([...usage.stops].filter(([, until]) => until === undefined || until.getTime() > now.getTime()));

/** Whether sends are stopped, and until the last of the stopping windows resets. */
export const sendsStopped = (usage: Usage, now: Date): Stop => {
  const ends = [...standing(usage, now).values()];
  const known = ends.flatMap((end) => (end === undefined ? [] : [end.getTime()]));
  if (known.length < ends.length) {
    return { kind: "unknownEnd" };
  }
  return known.length === 0 ? { kind: "none" } : { kind: "until", until: new Date(Math.max(...known)) };
};

/** Lets go of what has ended by now: the stop on sends, and the use of every window that has reset. */
export const lift = (usage: Usage, now: Date): Usage => ({
  windows: new Map([...usage.windows].map(([kind, window]) => [kind, settled(window, now)])),
  stops: standing(usage, now),
});

/** When the next window resets or the stop on sends ends. */
export const nextLift = (usage: Usage): Date | undefined =>
  [
    ...[...usage.windows.values()].flatMap((window) => (window.resetsAt === undefined ? [] : [window.resetsAt])),
    ...[...usage.stops.values()].flatMap((until) => (until === undefined ? [] : [until])),
  ]
    .toSorted((a, b) => a.getTime() - b.getTime())
    .at(0);
