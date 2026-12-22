import { readFileSync, writeFileSync } from "node:fs";
import type { ModelInfo } from "@anthropic-ai/claude-agent-sdk";
import { z } from "zod";

const kept = 20;
const efforts = ["low", "medium", "high", "xhigh", "max"] as const;

/**
 * The models a tab may choose: what Claude Code lists, then the ids typed in
 * before and the default for new tabs where it does not list them yet (a new
 * release works by its id before Claude Code's list names it).
 */
export const offeredModels = (
  listed: readonly ModelInfo[],
  remembered: readonly string[],
  defaultModel: string | undefined,
): readonly ModelInfo[] => {
  const known = new Set(listed.map((model) => model.value));
  const extra = [...(defaultModel === undefined ? [] : [defaultModel]), ...remembered].filter(
    (id, index, all) => !known.has(id) && all.indexOf(id) === index,
  );
  return [...listed, ...extra.map((id) => ({ value: id, displayName: id, description: "", supportedEffortLevels: [...efforts] }))];
};

type Listing = Promise<readonly ModelInfo[] | undefined>;

export const createModelList = (probe: () => Listing) => {
  const self = { listing: undefined as Listing | undefined };
  const keep = (listing: Listing): Listing => {
    self.listing = listing;
    const forget = (): void => {
      if (self.listing === listing) {
        self.listing = undefined;
      }
    };
    listing.then((models) => {
      if (models === undefined) {
        forget();
      }
    }, forget);
    return listing;
  };
  return async (running: Listing | undefined): Promise<readonly ModelInfo[]> =>
    (await (running === undefined ? (self.listing ?? keep(probe())) : keep(running))) ?? [];
};

/** A model chosen by id joins the remembered ones, newest first. */
export const rememberModel = (remembered: readonly string[], id: string): readonly string[] =>
  id === "" ? remembered : [id, ...remembered.filter((each) => each !== id)].slice(0, kept);

const file = z.array(z.string());

export const readModels = (path: string): readonly string[] => {
  try {
    const parsed = file.safeParse(JSON.parse(readFileSync(path, "utf8")));
    return parsed.success ? parsed.data : [];
  } catch {
    return [];
  }
};

export const writeModels = (path: string, models: readonly string[]): void => {
  writeFileSync(path, JSON.stringify(models), { mode: 0o600 });
};

/** The model and effort a Claude tab without its own choice runs on: Opus 5.6
    at high effort unless the host names others (an empty value: Claude's own). */
export const claudeDefaultsOf = (
  env: Readonly<Record<string, string | undefined>>,
): { readonly model: string | undefined; readonly effort: string | undefined } => {
  const model = env["DESK_CLAUDE_MODEL"] ?? "claude-opus-5-6";
  const effort = env["DESK_CLAUDE_EFFORT"] ?? "high";
  return { model: model === "" ? undefined : model, effort: effort === "" ? undefined : effort };
};
