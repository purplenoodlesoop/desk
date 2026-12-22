export type Mark =
  | { readonly kind: "none" }
  | { readonly kind: "needsYou"; readonly since: Date }
  | { readonly kind: "unseen"; readonly since: Date };

export type Signals = {
  readonly pendingSince: Date | undefined;
  readonly unseenSince: Date | undefined;
};

export type View = {
  readonly windowFocused: boolean;
  readonly shown: ReadonlySet<string>;
};

export const quiet: Signals = { pendingSince: undefined, unseenSince: undefined };

export const noView: View = { windowFocused: false, shown: new Set() };

export const isSeen = (view: View, tabId: string): boolean => view.windowFocused && view.shown.has(tabId);

export const markOf = (signals: Signals): Mark => {
  if (signals.pendingSince !== undefined) {
    return { kind: "needsYou", since: signals.pendingSince };
  }
  if (signals.unseenSince !== undefined) {
    return { kind: "unseen", since: signals.unseenSince };
  }
  return { kind: "none" };
};

export const turnFinished = (signals: Signals, view: View, tabId: string, now: Date): Signals => ({
  ...signals,
  unseenSince: isSeen(view, tabId) ? undefined : (signals.unseenSince ?? now),
});

export const pending = (signals: Signals, waiting: boolean, now: Date): Signals => ({
  ...signals,
  pendingSince: waiting ? (signals.pendingSince ?? now) : undefined,
});

export const viewed = (signals: Signals, view: View, tabId: string): Signals =>
  isSeen(view, tabId) ? { ...signals, unseenSince: undefined } : signals;

/** Read somewhere without a window: seen, whatever the window shows. */
export const seen = (signals: Signals): Signals => ({ ...signals, unseenSince: undefined });

const rank = (mark: Mark): number => {
  switch (mark.kind) {
    case "none": {
      return 0;
    }
    case "unseen": {
      return 1;
    }
    case "needsYou": {
      return 2;
    }
  }
};

export const shouldNotify = (before: Mark, after: Mark, view: View): boolean =>
  !view.windowFocused && rank(after) > rank(before);

export const strongest = (marks: readonly Mark[]): Mark =>
  marks.reduce<Mark>((best, mark) => (rank(mark) > rank(best) ? mark : best), { kind: "none" });

export const longestWaiting = (marks: ReadonlyMap<string, Mark>): string | undefined =>
  [...marks.entries()]
    .flatMap(([tabId, mark]) => (mark.kind === "none" ? [] : [{ tabId, since: mark.since.getTime(), rank: rank(mark) }]))
    .toSorted((a, b) => (a.rank === b.rank ? a.since - b.since : b.rank - a.rank))
    .at(0)?.tabId;
