import assert from "node:assert/strict";
import { test } from "node:test";
import type { AccountInfo, SDKRateLimitInfo } from "@anthropic-ai/claude-agent-sdk";
import fc from "fast-check";
import { z } from "zod";
import { judgeAccount, judgeInit } from "../src/gate/account.ts";
import { cleanEnvironment, scrubbed } from "../src/gate/environment.ts";
import { judgeRateLimit } from "../src/gate/limit.ts";
import { judgeSignIn } from "../src/gate/sign-in.ts";

const maybe = <T>(arbitrary: fc.Arbitrary<T>): fc.Arbitrary<T | undefined> => fc.option(arbitrary, { nil: undefined });

const providers = ["firstParty", "bedrock", "vertex", "foundry", "anthropicAws", "anthropicGoogleCloud", "mantle", "gateway"] as const;

const account: fc.Arbitrary<AccountInfo | undefined> = maybe(
  fc.record(
    {
      apiProvider: fc.constantFrom(...providers),
      subscriptionType: fc.oneof(fc.constantFrom("max", "pro", "team", ""), fc.string()),
      apiKeySource: fc.oneof(fc.constantFrom("none", "ANTHROPIC_API_KEY", "apiKeyHelper", "/login managed key"), fc.string()),
      email: fc.string(),
      tokenSource: fc.oneof(fc.constantFrom("CLAUDE_CODE_OAUTH_TOKEN", "claude.ai", "none"), fc.string()),
    },
    { requiredKeys: [] },
  ),
);

const source = maybe(fc.oneof(fc.constantFrom("none", "ANTHROPIC_API_KEY", "apiKeyHelper"), fc.string()));

await test("a session is admitted exactly when Claude Code reports a first-party subscription, or deskd's own token, and no API key", () => {
  fc.assert(
    fc.property(account, source, (info, initSource) => {
      const admitted = judgeAccount(info).kind === "admitted" && judgeInit(initSource).kind === "admitted";
      const rules =
        info !== undefined &&
        info.apiProvider === "firstParty" &&
        (info.tokenSource === "CLAUDE_CODE_OAUTH_TOKEN" ||
          (info.subscriptionType !== undefined && info.subscriptionType !== "")) &&
        (info.apiKeySource === undefined || info.apiKeySource === "none") &&
        initSource === "none";
      assert.equal(admitted, rules);
    }),
    { numRuns: 2000 },
  );
});

await test("claude auth status admits new sessions exactly for a claude.ai sign-in without an API key", () => {
  const status = fc.record(
    {
      loggedIn: fc.boolean(),
      authMethod: fc.oneof(fc.constantFrom("claude.ai", "console", "api_key", "oauth_token"), fc.string()),
      apiProvider: fc.oneof(fc.constantFrom(...providers), fc.string()),
      apiKeySource: fc.oneof(fc.constantFrom("ANTHROPIC_API_KEY", "apiKeyHelper"), fc.string()),
      loginExpiresAt: fc.date({ min: new Date("2020-01-01"), max: new Date("2030-01-01"), noInvalidDate: true }).map((date) => date.toISOString()),
    },
    { requiredKeys: ["loggedIn"] },
  );
  const now = new Date("2026-12-14T00:00:00Z");
  fc.assert(
    fc.property(fc.oneof(status.map((value) => JSON.stringify(value)), fc.string()), (output) => {
      const parsed = ((): unknown => {
        try {
          return JSON.parse(output);
        } catch {
          return undefined;
        }
      })();
      const judged = judgeSignIn(output, now);
      const record = z.record(z.string(), z.unknown()).safeParse(parsed);
      const fields = record.success ? record.data : {};
      const rules =
        fields["loggedIn"] === true &&
        fields["authMethod"] === "claude.ai" &&
        fields["apiProvider"] === "firstParty" &&
        !("apiKeySource" in fields);
      assert.equal(judged.verdict.kind === "admitted", rules);
      const expires = fields["loginExpiresAt"];
      if (rules && typeof expires === "string") {
        assert.equal(judged.expiringSoon, new Date(expires).getTime() - now.getTime() <= 3 * 24 * 60 * 60 * 1000);
      }
    }),
    { numRuns: 2000 },
  );
});

await test("a sign-in status is read around other output and with any date form, and a failure says why", () => {
  const now = new Date("2026-12-14T00:00:00Z");
  const status = { loggedIn: true, authMethod: "claude.ai", apiProvider: "firstParty", loginExpiresAt: "2027-01-10T10:26:25+02:00" };
  const noisy = judgeSignIn(`A new version is available.\n${JSON.stringify(status)}\n`, now);
  assert.equal(noisy.verdict.kind, "admitted");
  assert.equal(noisy.expiresAt?.toISOString(), "2027-01-10T08:26:25.000Z");
  const failed = judgeSignIn("", now, "exit 1: error: unknown option '--json'");
  assert.equal(failed.verdict.kind, "refused");
  assert.match(failed.verdict.kind === "refused" ? failed.verdict.reason : "", /unknown option '--json'/u);
  const odd = judgeSignIn("Not logged in. Run claude to sign in.", now);
  assert.match(odd.verdict.kind === "refused" ? odd.verdict.reason : "", /Not logged in/u);
});

await test("children run in a UTF-8 locale unless one is already set", () => {
  assert.equal(cleanEnvironment({ PATH: "/bin" })["LANG"], "en_US.UTF-8");
  assert.equal(cleanEnvironment({ LANG: "" })["LANG"], "en_US.UTF-8");
  assert.equal(cleanEnvironment({ LANG: "ru_RU.UTF-8" })["LANG"], "ru_RU.UTF-8");
  assert.equal(cleanEnvironment({ LC_ALL: "de_DE.UTF-8" })["LANG"], undefined);
});

await test("the plan is named as claude.ai sells it: the 20× Max tier is Ultra", () => {
  const now = new Date("2026-12-14T00:00:00Z");
  const status = { loggedIn: true, apiProvider: "firstParty", subscriptionType: "max" };
  assert.equal(judgeSignIn(JSON.stringify({ ...status, planTier: "max_20x" }), now).plan, "ultra");
  assert.equal(judgeSignIn(JSON.stringify({ ...status, planTier: "max_5x" }), now).plan, "max");
  assert.equal(judgeSignIn(JSON.stringify(status), now).plan, "max");
});

await test("sends stop exactly when extra usage is in use or the status is anything but allowed", () => {
  const info: fc.Arbitrary<SDKRateLimitInfo> = fc.record(
    {
      status: fc.oneof(fc.constantFrom("allowed", "allowed_warning", "rejected"), fc.string()) as fc.Arbitrary<SDKRateLimitInfo["status"]>,
      resetsAt: fc.integer({ min: 1_700_000_000, max: 1_900_000_000 }),
      rateLimitType: fc.constantFrom("five_hour", "seven_day", "seven_day_opus", "overage"),
      utilization: fc.double({ min: 0, max: 1, noNaN: true }),
      isUsingOverage: fc.boolean(),
      overageInUse: fc.boolean(),
    },
    { requiredKeys: ["status"] },
  );
  fc.assert(
    fc.property(info, (event) => {
      const verdict = judgeRateLimit(event);
      const stops =
        event.isUsingOverage === true ||
        event.overageInUse === true ||
        (event.status !== "allowed" && event.status !== "allowed_warning");
      assert.equal(verdict.kind === "stop", stops);
      if (verdict.kind === "stop" && event.resetsAt !== undefined) {
        assert.equal(verdict.until?.getTime(), event.resetsAt * 1000);
      }
    }),
    { numRuns: 2000 },
  );
});

await test("the environment filter removes every listed variable and keeps everything else", () => {
  const name = fc.oneof(fc.constantFrom(...scrubbed), fc.stringMatching(/^[A-Z_][A-Z0-9_]{0,20}$/u));
  fc.assert(
    fc.property(fc.dictionary(name, fc.string()), (env) => {
      const cleaned = cleanEnvironment(env);
      for (const listed of scrubbed) {
        assert.equal(listed in cleaned, false);
      }
      for (const [key, value] of Object.entries(env)) {
        const removable = (scrubbed as readonly string[]).includes(key) || key.startsWith("CLAUDE_CODE_USE_");
        assert.equal(cleaned[key], removable ? undefined : value);
      }
    }),
    { numRuns: 1000 },
  );
});
