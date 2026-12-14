import { z } from "zod";
import { field, type Patch } from "./blocks.ts";

const limit = 160;

const clip = (text: string): string => {
  const line = text.split("\n")[0] ?? "";
  return line.length > limit ? `${line.slice(0, limit)}…` : line;
};

const summaryFields = ["command", "file_path", "notebook_path", "pattern", "url", "query", "description", "skill", "subject", "prompt"];

export const summarize = (input: unknown): string => {
  const named = summaryFields.map((name) => field(input, name)).find((value) => value !== undefined);
  if (named !== undefined) {
    return clip(named);
  }
  const record = z.record(z.string(), z.unknown()).safeParse(input);
  const first = record.success ? Object.values(record.data).find((value) => typeof value === "string") : undefined;
  return typeof first === "string" ? clip(first) : "";
};

const prefixed = (prefix: string, text: string): readonly string[] =>
  text === "" ? [] : text.replace(/\n$/u, "").split("\n").map((line) => `${prefix}${line}`);

const header = (file: string): readonly string[] => [`--- ${file}`, `+++ ${file}`];

export const patchDiff = (patch: Patch, fallbackFile: string): string =>
  [
    ...header(patch.filePath ?? fallbackFile),
    ...patch.structuredPatch.flatMap((hunk) => [
      `@@ -${hunk.oldStart},${hunk.oldLines} +${hunk.newStart},${hunk.newLines} @@`,
      ...hunk.lines,
    ]),
  ].join("\n");

export const inputDiff = (name: string, input: unknown): string => {
  const file = field(input, "file_path") ?? "";
  if (name === "Edit") {
    return [
      ...header(file),
      "@@",
      ...prefixed("-", field(input, "old_string") ?? ""),
      ...prefixed("+", field(input, "new_string") ?? ""),
    ].join("\n");
  }
  if (name === "Write") {
    return [...header(file), "@@", ...prefixed("+", field(input, "content") ?? "")].join("\n");
  }
  return "";
};

export const editsFiles = (name: string): boolean => name === "Edit" || name === "Write" || name === "MultiEdit";
