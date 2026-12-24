import type { SessionConfigOption, SessionConfigSelectOption } from "@agentclientprotocol/sdk";
import { z } from "zod";

export type ModelChoice = { readonly value: string; readonly name: string; readonly efforts?: readonly string[] };

/** An effort the agent switches while it runs, and those its present model takes. */
export type EffortOption = { readonly configId: string; readonly current: string; readonly choices: readonly string[] };

export type Reported = {
  readonly model: ModelChoice | undefined;
  readonly provider: string | undefined;
  readonly choices: readonly ModelChoice[];
  readonly configId: string | undefined;
  readonly effort: EffortOption | undefined;
};

export const nothingReported: Reported = { model: undefined, provider: undefined, choices: [], configId: undefined, effort: undefined };

const flatten = (options: Extract<SessionConfigOption, { type: "select" }>["options"]): readonly SessionConfigSelectOption[] =>
  options.flatMap((entry) => ("group" in entry ? entry.options : [entry]));

const providerOf = (value: string, name: string): string | undefined => {
  const slash = value.indexOf("/");
  if (slash > 0) {
    return value.slice(0, slash);
  }
  const separator = name.indexOf(" / ");
  return separator > 0 ? name.slice(0, separator) : undefined;
};

const selectOf = (options: readonly SessionConfigOption[], category: string): Extract<SessionConfigOption, { type: "select" }> | undefined =>
  options.find((option): option is Extract<SessionConfigOption, { type: "select" }> => option.type === "select" && option.category === category);

/* Kiro names the efforts of each model it offers beside the protocol. */
const namedEfforts = z.object({ _meta: z.object({ kiro: z.object({ effortLevels: z.array(z.string()) }) }) }).transform(({ _meta: meta }) => meta.kiro.effortLevels);

const effortsOf = (option: SessionConfigSelectOption): readonly string[] => namedEfforts.safeParse(option).data ?? [];

export const reportedOf = (options: readonly SessionConfigOption[] | null | undefined): Reported => {
  const select = selectOf(options ?? [], "model");
  if (select === undefined) {
    return nothingReported;
  }
  const thought = selectOf(options ?? [], "thought_level");
  const effort = thought === undefined ? undefined : { configId: thought.id, current: thought.currentValue, choices: flatten(thought.options).map((option) => option.value) };
  const choices = flatten(select.options).map((option) => {
    const efforts = effortsOf(option);
    return {
      value: option.value,
      name: option.name,
      efforts: efforts.length === 0 && option.value === select.currentValue ? (effort?.choices ?? []) : efforts,
    };
  });
  const current = choices.find((choice) => choice.value === select.currentValue) ?? { value: select.currentValue, name: select.currentValue };
  return { model: current, provider: providerOf(current.value, current.name), choices, configId: select.id, effort };
};

const legacyModels = z.object({
  models: z.object({
    currentModelId: z.string(),
    availableModels: z.array(z.object({ modelId: z.string(), name: z.string() })),
  }),
});

/**
 * The model an agent reports the older way, as a session's `models` (Kiro
 * does): read for showing it; such an agent chooses its model at start.
 */
export const legacyModelsOf = (response: unknown): Reported => {
  const parsed = legacyModels.safeParse(response);
  if (!parsed.success) {
    return nothingReported;
  }
  const { currentModelId, availableModels } = parsed.data.models;
  const choices = availableModels.map((model) => ({ value: model.modelId, name: model.name }));
  const current = choices.find((choice) => choice.value === currentModelId) ?? { value: currentModelId, name: currentModelId };
  return { model: current, provider: providerOf(current.value, current.name), choices, configId: undefined, effort: undefined };
};

export type Reasoning = { readonly effort: string; readonly efforts: readonly string[] };

const metadata = z.object({ reasoning: z.object({ effort: z.string().min(1), effortLevels: z.array(z.string()) }) });

/** The effort a session runs at and those its model takes, as Kiro tells of them in its own notification. */
export const reasoningOf = (params: unknown): Reasoning | undefined => {
  const parsed = metadata.safeParse(params);
  return parsed.success ? { effort: parsed.data.reasoning.effort, efforts: parsed.data.reasoning.effortLevels } : undefined;
};

const consent = z.object({
  kiro: z.object({
    toolId: z.string(),
    command: z.string().optional(),
    consent: z.object({ capability: z.string(), resource: z.string(), askType: z.string(), workspaceRoot: z.string().optional() }),
  }),
});

/** What Kiro says of a request beside the protocol: the whole command, and the file as the project sees it. */
export type Consent = {
  readonly tool: string;
  readonly command: string | undefined;
  readonly capability: string;
  readonly resource: string;
  /** Asked only since no rule of Kiro's speaks of it. */
  readonly implicit: boolean;
  /** That, and inside the project. */
  readonly ordinary: boolean;
};

export const consentOf = (meta: unknown): Consent | undefined => {
  const parsed = consent.safeParse(meta);
  if (!parsed.success) {
    return undefined;
  }
  const { toolId, command, consent: asked } = parsed.data.kiro;
  return {
    tool: toolId,
    command,
    capability: asked.capability,
    resource: asked.resource,
    implicit: asked.askType === "implicit",
    ordinary: asked.askType === "implicit" && asked.workspaceRoot !== undefined,
  };
};

const anthropic = /anthropic/iu;

/**
 * Whether a model would be billed by Anthropic per use: one the agent reaches
 * through Anthropic itself. A Claude model another provider serves (an
 * employer's Kiro, say) is that provider's business.
 */
export const isAnthropic = (choice: ModelChoice): boolean => anthropic.test(providerOf(choice.value, choice.name) ?? "");

export const anthropicRefusal = (agent: string, choice: ModelChoice): string =>
  `${agent} is set to ${choice.name}, billed by Anthropic per use\n` +
  `desk never runs Claude on Anthropic's per-use billing; Claude tabs use your Claude subscription. Choose another model in ${agent}'s own settings, then send again.`;
