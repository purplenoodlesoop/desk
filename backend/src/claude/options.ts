import type { CanUseTool, EffortLevel, HookCallback, Options, PermissionMode } from "@anthropic-ai/claude-agent-sdk";
import type { Environment } from "../gate/environment.ts";

export const clientApp = "desk/0.1.0";

export type SessionSpec = {
  readonly claude: string;
  readonly cwd: string;
  readonly env: Environment;
  readonly resume: string | undefined;
  readonly permissionMode: PermissionMode | undefined;
  readonly model: string | undefined;
  readonly effort: EffortLevel | undefined;
  readonly instructions?: string;
  readonly canUseTool: CanUseTool;
  readonly stderr: (data: string) => void;
  readonly onEffort: (level: string) => void;
};

const reportEffort =
  (onEffort: (level: string) => void): HookCallback =>
  (input) => {
    if ("effort" in input) {
      onEffort(input.effort.level);
    }
    return Promise.resolve({});
  };

export const sessionOptions = (spec: SessionSpec): Options => ({
  pathToClaudeCodeExecutable: spec.claude,
  cwd: spec.cwd,
  settingSources: ["user", "project", "local"],
  settings: { forceLoginMethod: "claudeai" },
  settingsDelivery: "initialize",
  systemPrompt:
    spec.instructions === undefined
      ? { type: "preset", preset: "claude_code" }
      : { type: "preset", preset: "claude_code", append: spec.instructions },
  allowDangerouslySkipPermissions: true,
  thinking: { type: "adaptive", display: "summarized" },
  includePartialMessages: true,
  forwardSubagentText: true,
  agentProgressSummaries: true,
  promptSuggestions: true,
  canUseTool: spec.canUseTool,
  env: { ...spec.env, CLAUDE_AGENT_SDK_CLIENT_APP: clientApp },
  stderr: spec.stderr,
  hooks: { Stop: [{ hooks: [reportEffort(spec.onEffort)] }] },
  ...(spec.resume === undefined ? {} : { resume: spec.resume }),
  ...(spec.permissionMode === undefined ? {} : { permissionMode: spec.permissionMode }),
  ...(spec.model === undefined ? {} : { model: spec.model }),
  ...(spec.effort === undefined ? {} : { effort: spec.effort }),
});

const permissionModes: readonly PermissionMode[] = ["default", "acceptEdits", "bypassPermissions", "plan", "dontAsk", "auto"];

const effortLevels: readonly EffortLevel[] = ["low", "medium", "high", "xhigh", "max"];

export const asPermissionMode = (value: string | undefined): PermissionMode | undefined =>
  permissionModes.find((mode) => mode === value);

export const asEffort = (value: string | undefined): EffortLevel | undefined =>
  effortLevels.find((level) => level === value);
