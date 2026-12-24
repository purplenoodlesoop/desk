import type { AccountInfo, Options, SDKMessage, SDKUserMessage, SDKControlGetContextUsageResponse, SDKControlGetUsageResponse } from "@anthropic-ai/claude-agent-sdk";
import { createChannel } from "../src/claude/channel.ts";
import type { ClaudeQuery, Sdk } from "../src/claude/sdk.ts";

export type FakeProcess = {
  readonly options: Options;
  readonly received: SDKUserMessage[];
  readonly emit: (message: SDKMessage) => void;
  readonly closed: () => boolean;
  /** Ends the process's output, as when Claude Code exits. */
  readonly end: () => void;
  /** Every model the session switched this process to with setModel. */
  readonly models: (string | undefined)[];
};

export type FakeSdk = {
  readonly sdk: Sdk;
  readonly processes: FakeProcess[];
};

export const sdkMessage = (value: object): SDKMessage => value as unknown as SDKMessage;

export const initMessage = (sessionId: string, apiKeySource: string, model = "claude-test"): SDKMessage =>
  sdkMessage({
    type: "system",
    subtype: "init",
    apiKeySource,
    session_id: sessionId,
    uuid: crypto.randomUUID(),
    model,
    permissionMode: "default",
    slash_commands: [],
    mcp_servers: [],
    tools: [],
    cwd: "/",
    claude_code_version: "0",
    output_style: "default",
    skills: [],
    plugins: [],
  });

export const resultMessage = (sessionId: string): SDKMessage =>
  sdkMessage({ type: "result", subtype: "success", is_error: false, result: "", session_id: sessionId, uuid: crypto.randomUUID(), queued_turn_count: 0 });

export const settle = async (): Promise<void> => {
  for (let round = 0; round < 5; round += 1) {
    await new Promise((resolve) => {
      setImmediate(resolve);
    });
  }
};

export const fakeSdk = (account: AccountInfo): FakeSdk => {
  const processes: FakeProcess[] = [];
  const sdk: Sdk = {
    query: ({ prompt, options }) => {
      const output = createChannel<SDKMessage>();
      const state = { closed: false };
      const received: SDKUserMessage[] = [];
      const consume = async (): Promise<void> => {
        for await (const message of prompt) {
          received.push(message);
        }
      };
      consume().catch(() => undefined);
      const models: (string | undefined)[] = [];
      processes.push({ options, received, emit: output.push, closed: () => state.closed, models, end: output.end });
      const query: ClaudeQuery = {
        [Symbol.asyncIterator]: () => output.values[Symbol.asyncIterator](),
        accountInfo: () => Promise.resolve(account),
        interrupt: () => Promise.resolve(undefined),
        setPermissionMode: (mode) => Promise.resolve({ mode } as unknown as Awaited<ReturnType<ClaudeQuery["setPermissionMode"]>>),
        setModel: (model) => {
          models.push(model);
          return Promise.resolve();
        },
        applyFlagSettings: () => Promise.resolve(),
        supportedModels: () => Promise.resolve([]),
        getContextUsage: () =>
          Promise.resolve({ totalTokens: 10, maxTokens: 100, model: "claude-opus-5-5" } as unknown as SDKControlGetContextUsageResponse),
        mcpServerStatus: () => Promise.resolve([]),
        reconnectMcpServer: () => Promise.resolve(),
        toggleMcpServer: () => Promise.resolve(),
        stopTask: () => Promise.resolve(),
        usage_EXPERIMENTAL_MAY_CHANGE_DO_NOT_RELY_ON_THIS_API_YET: () =>
          Promise.resolve({ rate_limits: null } as unknown as SDKControlGetUsageResponse),
        close: () => {
          state.closed = true;
          output.end();
        },
      };
      return query;
    },
    getSessionMessages: () => Promise.resolve([]),
    getSessionInfo: () => Promise.resolve(undefined),
    listSessions: () => Promise.resolve([]),
    forkSession: () => Promise.reject(new Error("no such session")),
  };
  return { sdk, processes };
};
