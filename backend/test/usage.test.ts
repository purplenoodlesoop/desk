import assert from "node:assert/strict";
import { test } from "node:test";
import type { SDKControlGetUsageResponse } from "@anthropic-ai/claude-agent-sdk";
import { applyRateLimit, applyUsageReport, emptyUsage, lift, nextLift } from "../src/status/usage.ts";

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
  assert.equal(lifted.stop.kind, "none");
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
