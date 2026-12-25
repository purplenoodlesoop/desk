/* Says where two backends told different things: `node compare.ts <old> <new>`.
   Ends with 1 when they did. */
import { readFileSync } from "node:fs";

type Step = Readonly<Record<string, unknown>>;

const read = (path: string | undefined): readonly Step[] => JSON.parse(readFileSync(path ?? "", "utf8"));

/* An id is another one on each side, and stands for the same thing wherever it
   is told: each of the one side has one of the other. */
const id = /(?:[a-z]+:)?(?:id \d+(?::\d+)?|ask-\d+)/gu;
const names = { there: new Map<string, string>(), back: new Map<string, string>() };

const isSame = (one: unknown, other: unknown): boolean => {
  if (typeof one !== "string" || typeof other !== "string") {
    return JSON.stringify(one) === JSON.stringify(other);
  }
  const [ours, theirs] = [one.match(id) ?? [], other.match(id) ?? []];
  return (
    one.replaceAll(id, "#") === other.replaceAll(id, "#") &&
    ours.every((name, at) => {
      const match = theirs[at] ?? "";
      if (!names.there.has(name) && !names.back.has(match)) {
        names.there.set(name, match);
        names.back.set(match, name);
      }
      return names.there.get(name) === match && names.back.get(match) === name;
    })
  );
};

const differences = (one: unknown, other: unknown, path: string): readonly string[] => {
  if (typeof one === "object" && one !== null && typeof other === "object" && other !== null) {
    const renamed = Object.fromEntries(Object.entries(other).map(([key, value]) => [key.replaceAll(id, (name) => names.back.get(name) ?? name), value]));
    return differencesIn(one as Step, renamed, path);
  }
  return isSame(one, other) ? [] : [`  ${path}\n    old ${JSON.stringify(one)?.slice(0, 300) ?? "nothing"}\n    new ${JSON.stringify(other)?.slice(0, 300) ?? "nothing"}`];
};

const differencesIn = (one: Step, other: Step, path: string): readonly string[] =>
  [...new Set([...Object.keys(one), ...Object.keys(other)])].flatMap((key) => differences(one[key], other[key], `${path}.${key}`));

const [, , first, second] = process.argv;
const [old, now] = [read(first), read(second)];
const told = old.flatMap((step, at) => {
  const found = differences(step, now[at], "");
  return found.length === 0 ? [] : [`${String(at)} ${String(step["call"] ?? "start")} ${JSON.stringify(step["with"] ?? {}).slice(0, 120)}`, ...found];
});
process.stdout.write(`${told.join("\n")}\n${String(old.length)} steps, ${told.length === 0 ? "all the same" : "not the same"}\n`);
process.exit(told.length === 0 && old.length === now.length ? 0 : 1);
