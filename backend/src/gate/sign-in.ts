import { z } from "zod";
import { admitted, refused, type Verdict } from "./verdict.ts";

/* A token sign-in reports fields it has no value for as null (a token from
   `claude setup-token` has no expiry Claude Code knows): null reads as absent. */
const absent = <T extends z.ZodType>(schema: T) => schema.nullish().transform((value) => value ?? undefined);

const authStatus = z.object({
  loggedIn: z.boolean(),
  authMethod: absent(z.string()),
  apiProvider: absent(z.string()),
  apiKeySource: absent(z.unknown()),
  loginExpiresAt: absent(z.string()),
  subscriptionType: absent(z.string()),
  planTier: absent(z.string()),
});

/* The 20× Max tier is sold on claude.ai as Ultra; Claude Code still reports
   it as subscriptionType "max" with planTier "max_20x". */
const planNames: Readonly<Record<string, string>> = { max_20x: "ultra" };

const planOf = (status: z.infer<typeof authStatus>): string | undefined =>
  (status.planTier === undefined ? undefined : planNames[status.planTier]) ?? status.subscriptionType;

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

/* A subscription token from `claude setup-token` reads as oauth_token. deskd
   accepts it only when it put the token there itself, from its token file:
   every other way a token could arrive was removed from the environment. */
const verdictOf = (status: z.infer<typeof authStatus>, ownToken: boolean): Verdict => {
  if (!status.loggedIn) {
    return refused("Claude Code is not signed in");
  }
  if (status.authMethod !== "claude.ai" && !(ownToken && status.authMethod === "oauth_token")) {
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

/** The status object in what `claude auth status --json` printed, even when
 * other text (an update notice, a warning) comes before or after it. */
const parse = (text: string): unknown => {
  try {
    return JSON.parse(text);
  } catch {
    return undefined;
  }
};

const statusIn = (output: string): unknown => {
  const whole = parse(output);
  if (whole !== undefined) {
    return whole;
  }
  const start = output.indexOf("{");
  const end = output.lastIndexOf("}");
  return start !== -1 && end > start ? parse(output.slice(start, end + 1)) : undefined;
};

const dateOf = (text: string | undefined): Date | undefined => {
  if (text === undefined) {
    return undefined;
  }
  const date = new Date(text);
  return Number.isNaN(date.getTime()) ? undefined : date;
};

/** Why the status couldn't be judged, said so the reason can be acted on. */
const unreadable = (output: string, failure: string | undefined): string => {
  if (failure !== undefined) {
    return `claude auth status failed (${failure})`;
  }
  const said = output.trim().split("\n")[0]?.slice(0, 120) ?? "";
  return said === "" ? "claude auth status printed nothing" : `claude auth status printed no sign-in status: ${said}`;
};

export const judgeSignIn = (output: string, now: Date, failure?: string, ownToken = false): SignIn => {
  const parsed = authStatus.safeParse(statusIn(output));
  if (!parsed.success) {
    return { ...unknownSignIn, verdict: refused(unreadable(output, failure)) };
  }
  const expiresAt = dateOf(parsed.data.loginExpiresAt);
  return {
    verdict: verdictOf(parsed.data, ownToken),
    expiresAt,
    expiringSoon:
      expiresAt !== undefined && expiresAt.getTime() - now.getTime() <= reminderWindowMs,
    plan: planOf(parsed.data),
  };
};
