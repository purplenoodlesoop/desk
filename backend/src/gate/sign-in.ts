import { z } from "zod";
import { admitted, refused, type Verdict } from "./verdict.ts";

const authStatus = z.object({
  loggedIn: z.boolean(),
  authMethod: z.string().optional(),
  apiProvider: z.string().optional(),
  apiKeySource: z.unknown().optional(),
  loginExpiresAt: z.iso.datetime().optional(),
  subscriptionType: z.string().optional(),
});

export type SignIn = {
  readonly verdict: Verdict;
  readonly expiresAt: Date | undefined;
  readonly expiringSoon: boolean;
  readonly plan: string | undefined;
};

const reminderWindowMs = 3 * 24 * 60 * 60 * 1000;

export const unknownSignIn: SignIn = {
  verdict: refused("The sign-in has not been checked yet"),
  expiresAt: undefined,
  expiringSoon: false,
  plan: undefined,
};

const verdictOf = (status: z.infer<typeof authStatus>): Verdict => {
  if (!status.loggedIn) {
    return refused("Claude Code is not signed in");
  }
  if (status.authMethod !== "claude.ai") {
    return refused(`Claude Code is signed in with ${status.authMethod ?? "an unknown method"}, not claude.ai`);
  }
  if (status.apiProvider !== "firstParty") {
    return refused(`Claude Code would run on ${status.apiProvider ?? "an unknown provider"}, not the subscription`);
  }
  if (status.apiKeySource !== undefined) {
    return refused("Claude Code reports an API key");
  }
  return admitted;
};

export const judgeSignIn = (output: string, now: Date): SignIn => {
  const parsed = authStatus.safeParse(((): unknown => {
    try {
      return JSON.parse(output);
    } catch {
      return undefined;
    }
  })());
  if (!parsed.success) {
    return { ...unknownSignIn, verdict: refused("claude auth status was unreadable") };
  }
  const expiresAt =
    parsed.data.loginExpiresAt === undefined ? undefined : new Date(parsed.data.loginExpiresAt);
  return {
    verdict: verdictOf(parsed.data),
    expiresAt,
    expiringSoon:
      expiresAt !== undefined && expiresAt.getTime() - now.getTime() <= reminderWindowMs,
    plan: parsed.data.subscriptionType,
  };
};
