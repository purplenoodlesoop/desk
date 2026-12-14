import type { SDKRateLimitInfo } from "@anthropic-ai/claude-agent-sdk";

export type LimitVerdict =
  | { readonly kind: "allowed" }
  | { readonly kind: "stop"; readonly until: Date | undefined };

const secondsThreshold = 1e12;

export const epochToDate = (value: number): Date =>
  new Date(value < secondsThreshold ? value * 1000 : value);

const statusAllows = (status: string): boolean =>
  status === "allowed" || status === "allowed_warning";

export const judgeRateLimit = (info: SDKRateLimitInfo): LimitVerdict => {
  const overage = info.isUsingOverage === true || info.overageInUse === true;
  if (!overage && statusAllows(info.status)) {
    return { kind: "allowed" };
  }
  const resets = info.resetsAt ?? info.overageResetsAt;
  return { kind: "stop", until: resets === undefined ? undefined : epochToDate(resets) };
};
