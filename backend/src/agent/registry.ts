import { readFile } from "node:fs/promises";
import { isAbsolute } from "node:path";
import { z } from "zod";
import type { Environment } from "../gate/environment.ts";
import { executable, resolveExecutable } from "../host/login-env.ts";

export type AgentSpec = {
  readonly id: string;
  readonly name: string;
  readonly command: string;
  readonly args: readonly string[];
  readonly signIn: string;
};

export type KnownAgent = AgentSpec & { readonly path: string | undefined };

export const defaultAgents: readonly AgentSpec[] = [
  { id: "opencode", name: "OpenCode", command: "opencode", args: ["acp"], signIn: "opencode auth login" },
  { id: "omp", name: "oh-my-pi", command: "omp", args: ["acp"], signIn: "omp login" },
  /* An employer's Kiro: its CLI speaks ACP (kiro.dev/docs/cli/acp), and signs in
     with the account the employer gave, through its own login. */
  { id: "kiro", name: "Kiro", command: "kiro-cli", args: ["acp"], signIn: "kiro-cli login" },
];

const override = z.object({
  id: z.string().regex(/^[a-z0-9][a-z0-9_-]{0,31}$/u),
  name: z.string().min(1).optional(),
  command: z.string().min(1).optional(),
  args: z.array(z.string()).optional(),
  signIn: z.string().optional(),
  disabled: z.boolean().optional(),
});

const file = z.object({ agents: z.array(override) });

export type Override = z.infer<typeof override>;

export const parseOverrides = (text: string): readonly Override[] | string => {
  try {
    const parsed = file.safeParse(JSON.parse(text));
    return parsed.success ? parsed.data.agents : parsed.error.message;
  } catch (error) {
    return error instanceof Error ? error.message : String(error);
  }
};

const applied = (base: AgentSpec | undefined, change: Override): AgentSpec | undefined => {
  const command = change.command ?? base?.command;
  if (command === undefined) {
    return undefined;
  }
  return {
    id: change.id,
    name: change.name ?? base?.name ?? change.id,
    command,
    args: change.args ?? base?.args ?? [],
    signIn: change.signIn ?? base?.signIn ?? "",
  };
};

export const mergeAgents = (defaults: readonly AgentSpec[], overrides: readonly Override[]): readonly AgentSpec[] => {
  const merged = overrides.reduce<ReadonlyMap<string, AgentSpec>>((agents, change) => {
    const next = new Map(agents);
    const spec = change.disabled === true ? undefined : applied(agents.get(change.id), change);
    if (spec === undefined) {
      next.delete(change.id);
    } else {
      next.set(change.id, spec);
    }
    return next;
  }, new Map(defaults.map((spec) => [spec.id, spec])));
  return [...merged.values()];
};

export type RegistryDeps = {
  readonly file: string;
  readonly env: Environment;
  readonly log: (line: string) => void;
};

const readOverrides = async (deps: RegistryDeps): Promise<readonly Override[]> => {
  const text = await readFile(deps.file, "utf8").catch(() => undefined);
  if (text === undefined) {
    return [];
  }
  const parsed = parseOverrides(text);
  if (typeof parsed === "string") {
    deps.log(`agents: ${deps.file} ignored: ${parsed}`);
    return [];
  }
  return parsed;
};

const located = async (spec: AgentSpec, env: Environment): Promise<string | undefined> =>
  isAbsolute(spec.command) ? ((await executable(spec.command)) ? spec.command : undefined) : resolveExecutable(spec.command, env);

/* The sign-in runs in a shell tab, whose PATH need not hold the agent: the
   agent's own command word is replaced by the path deskd found it at. */
export const signInAt = (signIn: string, command: string, path: string | undefined): string =>
  path !== undefined && (signIn === command || signIn.startsWith(`${command} `)) ? `${path}${signIn.slice(command.length)}` : signIn;

export const loadAgents = async (deps: RegistryDeps): Promise<readonly KnownAgent[]> => {
  const specs = mergeAgents(defaultAgents, await readOverrides(deps));
  return Promise.all(
    specs.map(async (spec) => {
      const path = await located(spec, deps.env);
      return { ...spec, path, signIn: signInAt(spec.signIn, spec.command, path) };
    }),
  );
};
