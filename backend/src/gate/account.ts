import type { AccountInfo, SDKAssistantMessageError } from "@anthropic-ai/claude-agent-sdk";
import { admitted, refused, type Verdict } from "./verdict.ts";

export const judgeAccount = (account: AccountInfo | undefined): Verdict => {
  if (account === undefined) {
    return refused("Claude Code did not report which account it uses");
  }
  if (account.apiProvider !== "firstParty") {
    return refused(
      `Claude Code would run on ${account.apiProvider ?? "an unknown provider"}, not the claude.ai subscription`,
    );
  }
  /* A token deskd supplied itself (DESK_CLAUDE_TOKEN_FILE) reports no plan: it
     is the only way CLAUDE_CODE_OAUTH_TOKEN reaches a session, since every
     environment is scrubbed of it, and sign-in admitted that token as a
     claude.ai one before any session started. */
  const ownToken = account.tokenSource === "CLAUDE_CODE_OAUTH_TOKEN";
  if (!ownToken && (account.subscriptionType === undefined || account.subscriptionType === "")) {
    return refused("Claude Code is not signed in with a claude.ai subscription");
  }
  if (account.apiKeySource !== undefined && account.apiKeySource !== "none") {
    return refused(`Claude Code would use an API key from ${account.apiKeySource}`);
  }
  return admitted;
};

export const judgeInit = (apiKeySource: string | undefined): Verdict =>
  apiKeySource === "none"
    ? admitted
    : refused(`The session reported an API key from ${apiKeySource ?? "an unknown source"}`);

const signInErrors: ReadonlySet<string> = new Set<SDKAssistantMessageError>([
  "authentication_failed",
  "oauth_org_not_allowed",
  "account_on_hold",
  "verification_required",
  "billing_error",
  "cloud_credential_error",
]);

export const isSignInError = (error: string): boolean => signInErrors.has(error);
