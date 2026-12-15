export const scrubbed = [
  "ANTHROPIC_API_KEY",
  "ANTHROPIC_AUTH_TOKEN",
  "ANTHROPIC_BASE_URL",
  "ANTHROPIC_UNIX_SOCKET",
  "ANTHROPIC_PROFILE",
  "ANTHROPIC_IDENTITY_TOKEN_FILE",
  "ANTHROPIC_ORGANIZATION_ID",
  "ANTHROPIC_WORKSPACE_ID",
  "ANTHROPIC_AWS_BASE_URL",
  "ANTHROPIC_BEDROCK_BASE_URL",
  "ANTHROPIC_BEDROCK_MANTLE_BASE_URL",
  "ANTHROPIC_VERTEX_BASE_URL",
  "ANTHROPIC_VERTEX_PROJECT_ID",
  "ANTHROPIC_FOUNDRY_API_KEY",
  "ANTHROPIC_FOUNDRY_AUTH_TOKEN",
  "ANTHROPIC_FOUNDRY_BASE_URL",
  "ANTHROPIC_FOUNDRY_RESOURCE",
  "AWS_BEARER_TOKEN_BEDROCK",
  "CLAUDE_CODE_API_BASE_URL",
  "CLAUDE_CODE_HOST_AUTH_ENV_VAR",
  "CLAUDE_CODE_HOST_CREDS_FILE",
  "CLAUDE_CODE_USE_ANTHROPIC_AWS",
  "CLAUDE_CODE_USE_ANTHROPIC_GOOGLE_CLOUD",
  "CLAUDE_CODE_USE_BEDROCK",
  "CLAUDE_CODE_USE_FOUNDRY",
  "CLAUDE_CODE_USE_GATEWAY",
  "CLAUDE_CODE_USE_MANTLE",
  "CLAUDE_CODE_USE_VERTEX",
  "CLAUDE_CODE_OAUTH_TOKEN",
] as const;

const scrubbedSet: ReadonlySet<string> = new Set(scrubbed);

const providerSwitch = "CLAUDE_CODE_USE_";

export const isScrubbed = (name: string): boolean =>
  scrubbedSet.has(name) || name.startsWith(providerSwitch);

export type Environment = Readonly<Record<string, string>>;

export const cleanEnvironment = (
  env: Readonly<Record<string, string | undefined>>,
): Environment =>
  Object.fromEntries(
    Object.entries(env).flatMap(([name, value]) =>
      value === undefined || isScrubbed(name) ? [] : [[name, value]],
    ),
  );

const agentScrubbedPrefixes = ["ANTHROPIC_", "CLAUDE_CODE_"] as const;

export const isScrubbedForAgents = (name: string): boolean =>
  isScrubbed(name) || agentScrubbedPrefixes.some((prefix) => name.startsWith(prefix));

export const agentEnvironment = (env: Environment, extraPath: readonly string[]): Environment => {
  const kept = Object.fromEntries(Object.entries(env).filter(([name]) => !isScrubbedForAgents(name)));
  const path = [...(env["PATH"] ?? "").split(":"), ...extraPath].filter((dir) => dir !== "");
  return { ...kept, PATH: [...new Set(path)].join(":") };
};
