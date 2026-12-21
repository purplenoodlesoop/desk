import assert from "node:assert/strict";
import { test } from "node:test";
import { sessionEnvironment } from "../src/host/session-env.ts";

await test("the host's session variables and secrets reach sessions; a provider key never does, either way", () => {
  const files: Record<string, string> = { "/k": "board-secret", "/api": "sk-ant-x" };
  const env = sessionEnvironment(
    {
      DESK_SESSION_ENV: JSON.stringify({ LOOP_CLONE: "/var/lib/loop/loop", ANTHROPIC_API_KEY: "no", CLAUDE_CODE_USE_BEDROCK: "1" }),
      DESK_SESSION_SECRETS: JSON.stringify({ AGENTBOARD_KEY: "/k", ANTHROPIC_AUTH_TOKEN: "/api", MISSING: "/nowhere" }),
    },
    (file) => files[file],
    () => undefined,
  );
  assert.deepEqual(env, { LOOP_CLONE: "/var/lib/loop/loop", AGENTBOARD_KEY: "board-secret" });
  assert.deepEqual(sessionEnvironment({ DESK_SESSION_ENV: "not json" }, () => undefined, () => undefined), {});
});
