import type { SessionConfigOption, SessionConfigSelectOption } from "@agentclientprotocol/sdk";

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

const anthropic = /anthropic/iu;

const claude = /(?:^|[^a-z])claude(?:[^a-z]|$)/iu;

export const isAnthropic = (choice: ModelChoice): boolean => {
  const provider = providerOf(choice.value, choice.name) ?? "";
  return anthropic.test(provider) || claude.test(choice.value) || claude.test(choice.name);
};

export const anthropicRefusal = (agent: string, choice: ModelChoice): string =>
  `${agent} is set to ${choice.name}, a Claude model\n` +
  `desk runs Claude only on your Claude subscription, in Claude tabs, never through an API key. Choose another model in ${agent}'s own settings, then send again.`;
