import {
  forkSession,
  getSessionInfo,
  getSessionMessages,
  listSessions,
  query,
  type Options,
  type Query,
  type SDKMessage,
  type SDKUserMessage,
} from "@anthropic-ai/claude-agent-sdk";

export type ClaudeQuery = AsyncIterable<SDKMessage> &
  Pick<
    Query,
    | "accountInfo"
    | "interrupt"
    | "setPermissionMode"
    | "setModel"
    | "applyFlagSettings"
    | "supportedModels"
    | "getContextUsage"
    | "mcpServerStatus"
    | "reconnectMcpServer"
    | "toggleMcpServer"
    | "stopTask"
    | "usage_EXPERIMENTAL_MAY_CHANGE_DO_NOT_RELY_ON_THIS_API_YET"
    | "close"
  >;

export type Sdk = {
  readonly query: (params: { readonly prompt: AsyncIterable<SDKUserMessage>; readonly options: Options }) => ClaudeQuery;
  readonly getSessionMessages: typeof getSessionMessages;
  readonly getSessionInfo: typeof getSessionInfo;
  readonly listSessions: typeof listSessions;
  readonly forkSession: typeof forkSession;
};

export const agentSdk: Sdk = {
  query: (params) => query({ prompt: params.prompt, options: params.options }),
  getSessionMessages,
  getSessionInfo,
  listSessions,
  forkSession,
};
