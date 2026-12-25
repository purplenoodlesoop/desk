/* Says where two backends told different things in a story:
   `node compare.ts <story> <old> <new>`. Ends with 1 when they did where it is
   not meant. */
import { readFileSync } from "node:fs";
import { cut, meant, running } from "./meant.ts";

type Step = Readonly<Record<string, unknown>>;

const read = (path: string | undefined): readonly Step[] => JSON.parse(readFileSync(path ?? "", "utf8"));

/* An id is another one on each side, and stands for the same thing wherever it
   is told: each of the one side has one of the other. */
const id = /(?:id \d+(?::\d+)?)/gu;
const names = { there: new Map<string, string>(), back: new Map<string, string>() };

const isSame = (one: unknown, other: unknown): boolean => {
  /* The line of how long a turn took has a name of its own on one side while the
     turn is heard, and the turn's when it is read from disk. */
  if (typeof one === "string" && typeof other === "string" && one.startsWith("worked:") && other.startsWith("worked:")) {
    return true;
  }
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

const [, , story = "", first, second] = process.argv;
const [old, now] = [read(first), read(second)];
const counted = new Map<string, number>();

const isMeant = (difference: string, call: unknown): boolean => {
  const path = difference.trimStart().split("\n")[0] ?? "";
  const found = meant.find((each) => each.story.test(story) && each.path.test(path) && (each.call === undefined || each.call === call));
  if (found !== undefined) {
    counted.set(found.why, (counted.get(found.why) ?? 0) + 1);
  }
  return found !== undefined;
};

/* The last three calls of `cut` read its conversations. */
const inShort = (step: Step | undefined): readonly string[] =>
  ((step?.["answer"] as { readonly body?: { readonly items?: readonly Step[] } } | undefined)?.body?.items ?? []).map((item) => {
    const [kind = "", value] = Object.entries(item).find(([key]) => !["at", "id", "parentToolUseId"].includes(key)) ?? [];
    return typeof value === "string" && kind !== "workedMs" ? `${kind}: ${value}` : kind;
  });

if (story === "cut") {
  const wrong = ([["old", old], ["kelp", now]] as const).flatMap(([side, steps]) =>
    (["a", "b", "c"] as const).flatMap((tab, at) => differences(cut[side][tab], inShort(steps.at(at - 3)), `${side}.${tab}`)),
  );
  /* Who listens hears of no turn that ended, for none has. */
  const stop = now.find((step) => step["call"] === "stop");
  wrong.push(...differences({ others: [], last: {} }, stop?.["events"], "kelp.stop"));
  process.stdout.write(`${wrong.join("\n")}\ncut: ${wrong.length === 0 ? "each as it is meant" : "not as it is meant"}\n`);
  process.exit(wrong.length === 0 ? 0 : 1);
}

/* A state that changes by itself may fall into the next step on one side. It has
   to be the same one. */
type Last = Record<string, unknown>;
const lastOf = (step: Step | undefined): Last => (step?.["events"] as { readonly last?: Last } | undefined)?.last ?? {};
const settle = (some: readonly Step[], others: readonly Step[]): void => {
  for (const [at, step] of some.entries()) {
    for (const [key, value] of Object.entries(lastOf(step))) {
      const there = Object.fromEntries(Object.entries(lastOf(others[at + 1])).map(([name, each]) => [name.replaceAll(id, "#"), [name, each]] as const));
      const [name = "", moved] = (there[key.replaceAll(id, "#")] ?? []) as [string?, unknown?];
      const isThere = Object.keys(lastOf(others[at])).some((one) => one.replaceAll(id, "#") === key.replaceAll(id, "#"));
      const isHere = Object.keys(lastOf(some[at + 1])).some((one) => one.replaceAll(id, "#") === key.replaceAll(id, "#"));
      const bare = (one: unknown): string => JSON.stringify(one).replaceAll(id, "#");
      if (moved !== undefined && !isThere && !isHere && bare(moved) === bare(value)) {
        delete lastOf(step)[key];
        delete lastOf(others[at + 1])[name];
      }
    }
  }
};
if (story === "rest") {
  const asked = (steps: readonly Step[]): readonly unknown[] => steps.filter((step) => step["call"] === "running").map((step) => (step["answer"] as { readonly running: unknown }).running);
  const wrong = ([["old", old], ["kelp", now]] as const).flatMap(([side, steps]) => differences(running[side], asked(steps), `${side}.running`));
  if (wrong.length > 0) {
    process.stdout.write(`${wrong.join("\n")}\nrest: not as it is meant\n`);
    process.exit(1);
  }
  for (const step of [...old, ...now]) {
    if (step["call"] === "running") {
      delete (step as Record<string, unknown>)["answer"];
    }
  }
}

settle(old, now);
settle(now, old);

const told = old.flatMap((step, at) => {
  const found = differences(step, now[at], "").filter((difference) => !isMeant(difference, step["call"]));
  return found.length === 0 ? [] : [`${String(at)} ${String(step["call"] ?? "start")} ${JSON.stringify(step["with"] ?? {}).slice(0, 120)}`, ...found];
});
for (const [why, count] of counted) {
  told.length === 0 && process.stdout.write(`meant, ${String(count)} times: ${why}\n`);
}
process.stdout.write(`${told.join("\n")}\n${story}: ${String(old.length)} steps, ${told.length === 0 ? "all the same" : "not the same"}\n`);
process.exit(told.length === 0 && old.length === now.length ? 0 : 1);
