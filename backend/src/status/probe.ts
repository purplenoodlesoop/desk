import type { AccountInfo, SDKControlGetUsageResponse, SDKUserMessage } from "@anthropic-ai/claude-agent-sdk";
import { createChannel } from "../claude/channel.ts";
import { describe } from "../host/log.ts";
import { sessionOptions } from "../claude/options.ts";
import type { Sdk } from "../claude/sdk.ts";
import { judgeAccount } from "../gate/account.ts";
import type { Environment } from "../gate/environment.ts";

export type ProbeDeps = {
  readonly sdk: Sdk;
  readonly env: Environment;
  readonly claude: () => Promise<string | undefined>;
  readonly cwd: string;
  readonly log: (line: string) => void;
};

export type Probed = {
  readonly account: AccountInfo;
  readonly report: SDKControlGetUsageResponse;
};

export const probeUsage = async (deps: ProbeDeps): Promise<Probed | undefined> => {
  const claude = await deps.claude();
  if (claude === undefined) {
    return undefined;
  }
  const input = createChannel<SDKUserMessage>();
  const query = deps.sdk.query({
    prompt: input.values,
    options: {
      ...sessionOptions({
        claude,
        cwd: deps.cwd,
        env: deps.env,
        resume: undefined,
        permissionMode: undefined,
        model: undefined,
        effort: undefined,
        canUseTool: () => Promise.resolve({ behavior: "deny", message: "desk's usage probe runs no tools" }),
        stderr: () => undefined,
        onEffort: () => undefined,
      }),
      persistSession: false,
    },
  });
  try {
    const account = await query.accountInfo();
    if (judgeAccount(account).kind !== "admitted") {
      return undefined;
    }
    const report = await query.usage_EXPERIMENTAL_MAY_CHANGE_DO_NOT_RELY_ON_THIS_API_YET({ skipBehaviors: true });
    return { account, report };
  } catch (error: unknown) {
    deps.log(`usage probe failed: ${describe(error)}`);
    return undefined;
  } finally {
    input.end();
    query.close();
  }
};
