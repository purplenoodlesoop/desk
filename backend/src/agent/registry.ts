import { readFile } from "node:fs/promises";
import { isAbsolute } from "node:path";
import { z } from "zod";
import type { Environment } from "../gate/environment.ts";
import { executable, resolveExecutable } from "../host/login-env.ts";

/** The model that reads an agent's actions on auto, and what its process is
    started with. `notes` are the folders, under the home folder, of what was
    written for the agent to read. */
export type JudgeSpec = { readonly name: string; readonly model: string; readonly effort: string; readonly args: readonly string[]; readonly notes?: readonly string[] };

export type AgentSpec = {
  readonly id: string;
  readonly name: string;
  readonly command: string;
  readonly args: readonly string[];
  readonly signIn: string;
  /* How the agent's command is told what a tab starts with, where it takes
     it on its command line: the flag before a model and before an effort,
     and the arguments that let its tools run unasked. */
  readonly modelFlag?: string;
  readonly effortFlag?: string;
  readonly trustArgs?: readonly string[];
  /* An agent that can switch model and effort while it runs: the arguments
     that start it so. The owner's tabs are started with these and none of the
     flags; a tab a program opened, whose tools run unasked, with the flags. */
  readonly liveArgs?: readonly string[];
  /** The model and effort of a tab that was given none, where the agent offers them. */
  readonly model?: string;
  readonly effort?: string;
  /** What reads its actions on auto. Without one its tabs always ask. */
  readonly judge?: JudgeSpec;
  /** This machine's own commands that only read, by their name, with what they
      do: the judge cannot see into them, and is told. */
  readonly reads?: Readonly<Record<string, string>>;
  /** The arguments that update the agent in place, where it updates itself;
      deskd runs them once a day (see host/agent-updates.ts). */
  readonly update?: readonly string[];
};

export type KnownAgent = AgentSpec & { readonly path: string | undefined };

export const defaultAgents: readonly AgentSpec[] = [
  { id: "opencode", name: "OpenCode", command: "opencode", args: ["acp"], signIn: "opencode auth login" },
  { id: "omp", name: "oh-my-pi", command: "omp", args: ["acp"], signIn: "omp login" },
  /* An employer's Kiro: its CLI speaks ACP (kiro.dev/docs/cli/acp), and signs in
     with the account the employer gave, through its own login. */
  {
    id: "kiro",
    name: "Kiro",
    command: "kiro-cli",
    args: ["acp"],
    signIn: "kiro-cli login",
    modelFlag: "--model",
    effortFlag: "--effort",
    trustArgs: ["--trust-all-tools"],
    liveArgs: ["--agent-engine", "v3"],
    model: "claude-opus-5.5",
    effort: "high",
    judge: { name: "Haiku", model: "claude-haiku-5.5", effort: "low", args: ["--agent-engine", "v3", "--workspace-trust", "untrusted"], notes: [".kiro/memory", ".kiro/steering", ".kiro/skills"] },
    update: ["update"],
  },
];

const override = z.object({
  id: z.string().regex(/^[a-z0-9][a-z0-9_-]{0,31}$/u),
  name: z.string().min(1).optional(),
  command: z.string().min(1).optional(),
  args: z.array(z.string()).optional(),
  signIn: z.string().optional(),
  modelFlag: z.string().min(1).optional(),
  effortFlag: z.string().min(1).optional(),
  trustArgs: z.array(z.string()).optional(),
  liveArgs: z.array(z.string()).optional(),
  model: z.string().min(1).optional(),
  effort: z.string().min(1).optional(),
  judge: z.object({ name: z.string().min(1), model: z.string().min(1), effort: z.string(), args: z.array(z.string()), notes: z.array(z.string()).default([]) }).optional(),
  reads: z.record(z.string().regex(/^[\w.-]+$/u), z.string().min(1)).optional(),
  update: z.array(z.string()).optional(),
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
  const modelFlag = change.modelFlag ?? base?.modelFlag;
  const effortFlag = change.effortFlag ?? base?.effortFlag;
  const trustArgs = change.trustArgs ?? base?.trustArgs;
  const liveArgs = change.liveArgs ?? base?.liveArgs;
  const model = change.model ?? base?.model;
  const effort = change.effort ?? base?.effort;
  const judge = change.judge ?? base?.judge;
  const reads = change.reads ?? base?.reads;
  const update = change.update ?? base?.update;
  return {
    id: change.id,
    name: change.name ?? base?.name ?? change.id,
    command,
    args: change.args ?? base?.args ?? [],
    signIn: change.signIn ?? base?.signIn ?? "",
    ...(modelFlag === undefined ? {} : { modelFlag }),
    ...(effortFlag === undefined ? {} : { effortFlag }),
    ...(trustArgs === undefined ? {} : { trustArgs }),
    ...(liveArgs === undefined ? {} : { liveArgs }),
    ...(model === undefined ? {} : { model }),
    ...(effort === undefined ? {} : { effort }),
    ...(judge === undefined ? {} : { judge }),
    ...(reads === undefined ? {} : { reads }),
    ...(update === undefined ? {} : { update }),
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

/** Whether a tab's tools run unasked. */
export const trusting = (permissionMode: string | undefined): boolean => permissionMode === "bypassPermissions";

/** Whether a tab's model and effort are given on the agent's command line, not switched while it runs. */
export const byFlags = (spec: AgentSpec, permissionMode: string | undefined): boolean => spec.liveArgs === undefined || trusting(permissionMode);

type Wanted = { readonly model: string | undefined; readonly effort: string | undefined; readonly permissionMode: string | undefined };

const flagsFor = (spec: AgentSpec, wanted: Wanted): readonly string[] => [
  ...(spec.modelFlag === undefined || wanted.model === undefined ? [] : [spec.modelFlag, wanted.model]),
  ...(spec.effortFlag === undefined || wanted.effort === undefined ? [] : [spec.effortFlag, wanted.effort]),
  ...(trusting(wanted.permissionMode) ? (spec.trustArgs ?? []) : []),
];

/**
 * The agent's command line for a tab: its own arguments, then those that let it
 * switch while it runs, or the model, effort and trust the tab starts with, each
 * only where the agent takes it.
 */
export const argsFor = (
  spec: AgentSpec,
  wanted: Wanted,
): readonly string[] => [
  ...spec.args,
  ...(byFlags(spec, wanted.permissionMode) ? flagsFor(spec, wanted) : (spec.liveArgs ?? [])),
];

export const loadAgents = async (deps: RegistryDeps): Promise<readonly KnownAgent[]> => {
  const specs = mergeAgents(defaultAgents, await readOverrides(deps));
  return Promise.all(
    specs.map(async (spec) => {
      const path = await located(spec, deps.env);
      return { ...spec, path, signIn: signInAt(spec.signIn, spec.command, path) };
    }),
  );
};
