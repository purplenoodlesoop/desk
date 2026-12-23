import assert from "node:assert/strict";
import { test } from "node:test";
import type { SDKControlGetUsageResponse } from "@anthropic-ai/claude-agent-sdk";
import { applyRateLimit, applyUsageReport, emptyUsage, lift, nextLift, sendsStopped } from "../src/status/usage.ts";

const at = (text: string): Date => new Date(text);
const reset = at("2026-12-19T22:00:00Z");
const nextReset = at("2026-12-26T22:00:00Z");
const before = at("2026-12-19T18:00:00Z");
const after = at("2026-12-19T22:01:00Z");
const epoch = (date: Date): number => date.getTime() / 1000;

const reached = applyRateLimit(
  applyRateLimit(emptyUsage, { rateLimitType: "seven_day", status: "allowed_warning", utilization: 0.99, resetsAt: epoch(reset) }, before),
  { rateLimitType: "seven_day", status: "rejected", utilization: 1, resetsAt: epoch(reset) },
  before,
);

const weekly = (usage: typeof reached): { readonly utilization: number | undefined; readonly level: string | undefined } => {
  const window = usage.windows.get("seven_day");
  return { utilization: window?.utilization, level: window?.level };
};

await test("a percentage left out keeps the last one known, but never past the window's reset", () => {
  const sameWeek = applyRateLimit(reached, { rateLimitType: "seven_day", status: "rejected", resetsAt: epoch(reset) }, before);
  assert.deepEqual(weekly(sameWeek), { utilization: 1, level: "reached" });

  const fresh = { utilization: 0, level: "allowed" };
  const allowed = { rateLimitType: "seven_day", status: "allowed" } as const;
  assert.deepEqual(weekly(applyRateLimit(reached, { ...allowed, resetsAt: epoch(nextReset) }, after)), fresh);
  assert.deepEqual(weekly(applyRateLimit(reached, allowed, after)), fresh);
  assert.deepEqual(weekly(applyRateLimit(reached, { ...allowed, resetsAt: epoch(nextReset) }, before)), fresh);

  assert.equal(nextLift(reached)?.getTime(), reset.getTime());
  const lifted = lift(reached, after);
  assert.deepEqual(weekly(lifted), fresh);
  assert.equal(sendsStopped(lifted, after).kind, "none");
  assert.equal(nextLift(lifted), undefined);
});

await test("a usage report on the next week does not keep the last week's reached limit", () => {
  const report = {
    rate_limits: { seven_day: { utilization: 2, resets_at: nextReset.toISOString() } },
  } as unknown as SDKControlGetUsageResponse;
  assert.deepEqual(weekly(applyUsageReport(reached, report, after)), { utilization: 0.02, level: "allowed" });

  const late = {
    rate_limits: { seven_day: { utilization: 100, resets_at: reset.toISOString() } },
  } as unknown as SDKControlGetUsageResponse;
  const settled = applyUsageReport(lift(reached, after), late, after);
  assert.deepEqual(weekly(settled), { utilization: 0, level: "allowed" });
  assert.equal(nextLift(settled), undefined);
});

const report = (limits: object): SDKControlGetUsageResponse => ({ rate_limits: limits }) as unknown as SDKControlGetUsageResponse;

await test("a limit reset ahead of its time opens sends again; one still full, or not reported on, does not", () => {
  const week = (utilization: number | null): object => ({ utilization, resets_at: reset.toISOString() });
  const stopAfter = (limits: object): string => sendsStopped(applyUsageReport(reached, report(limits), before), before).kind;

  assert.equal(sendsStopped(reached, before).kind, "until");
  assert.equal(stopAfter({ seven_day: week(0) }), "none");
  assert.deepEqual(weekly(applyUsageReport(reached, report({ seven_day: week(0) }), before)), { utilization: 0, level: "allowed" });
  assert.equal(stopAfter({ seven_day: week(0), seven_day_opus: week(100) }), "none");
  assert.equal(stopAfter({ seven_day: week(100), five_hour: week(0) }), "until");
  assert.equal(stopAfter({ seven_day: week(null) }), "until");
  assert.equal(stopAfter({}), "until");

  const unnamed = applyRateLimit(emptyUsage, { status: "rejected" }, before);
  assert.equal(sendsStopped(unnamed, before).kind, "unknownEnd");
  assert.equal(sendsStopped(applyUsageReport(unnamed, report({ seven_day: week(0) }), before), before).kind, "none");

  const allowed = applyRateLimit(reached, { rateLimitType: "seven_day", status: "allowed", resetsAt: epoch(reset) }, before);
  assert.equal(sendsStopped(allowed, before).kind, "none");
});
