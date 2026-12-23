import type { SessionConfigOption, SessionConfigSelectOption } from "@agentclientprotocol/sdk";
import { z } from "zod";

export type ModelChoice = { readonly value: string; readonly name: string };

export type Reported = {
  readonly model: ModelChoice | undefined;
  readonly provider: string | undefined;
  readonly choices: readonly ModelChoice[];
  readonly configId: string | undefined;
};

export const nothingReported: Reported = { model: undefined, provider: undefined, choices: [], configId: undefined };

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

export const reportedOf = (options: readonly SessionConfigOption[] | null | undefined): Reported => {
  const select = (options ?? []).find(
    (option): option is Extract<SessionConfigOption, { type: "select" }> => option.type === "select" && option.category === "model",
  );
  if (select === undefined) {
    return nothingReported;
  }
  const choices = flatten(select.options).map((option) => ({ value: option.value, name: option.name }));
  const current = choices.find((choice) => choice.value === select.currentValue) ?? { value: select.currentValue, name: select.currentValue };
  return { model: current, provider: providerOf(current.value, current.name), choices, configId: select.id };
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
  return { model: current, provider: providerOf(current.value, current.name), choices, configId: undefined };
};

export type Reasoning = { readonly effort: string; readonly efforts: readonly string[] };

const metadata = z.object({ reasoning: z.object({ effort: z.string().min(1), effortLevels: z.array(z.string()) }) });

/** The effort a session runs at and those its model takes, as Kiro tells of them in its own notification. */
export const reasoningOf = (params: unknown): Reasoning | undefined => {
  const parsed = metadata.safeParse(params);
  return parsed.success ? { effort: parsed.data.reasoning.effort, efforts: parsed.data.reasoning.effortLevels } : undefined;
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
