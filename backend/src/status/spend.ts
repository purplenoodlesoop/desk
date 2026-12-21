/**
 * What each Claude tab has spent of the weekly limit. Claude Code reports a
 * session's cost so far with every turn; a tab's spend in a week is the sum
 * of what each turn added. The week is named by the time the weekly limit
 * resets, so a new week starts every tab from nothing.
 */
export type Spend = {
  readonly week: string;
  readonly spent: number;
  /** The session's cost so far as last reported, to take each turn's part. */
  readonly seen: number | undefined;
};

/** All of desk's tabs together, closed ones included. */
export const everyTab = "*";

export type Spends = ReadonlyMap<string, Spend>;

const inWeek = (spend: Spend | undefined, week: string): number => (spend?.week === week ? spend.spent : 0);

/**
 * A turn ended with the session's cost so far at [total]. A total below the
 * last one is a new conversation's. A session resumed from before desk kept
 * its cost counts from here, since its earlier turns belong to weeks desk
 * never saw.
 */
export const recordTurn = (spends: Spends, tabId: string, total: number, resumed: boolean, week: string): Spends => {
  const tab = spends.get(tabId);
  const seen = tab?.seen;
  const added = ((): number => {
    if (seen === undefined) {
      return resumed ? 0 : total;
    }
    return total >= seen ? total - seen : total;
  })();
  const desk = spends.get(everyTab);
  return new Map([
    ...spends,
    [tabId, { week, spent: inWeek(tab, week) + added, seen: total }],
    [everyTab, { week, spent: inWeek(desk, week) + added, seen: undefined }],
  ]);
};

/**
 * The share of the weekly limit a tab has used: its part of what desk spent
 * this week, of the share of the limit used so far.
 */
export const shareOf = (spends: Spends, tabId: string, week: string | undefined, utilization: number): number => {
  if (week === undefined) {
    return 0;
  }
  const total = inWeek(spends.get(everyTab), week);
  return total <= 0 ? 0 : (utilization * inWeek(spends.get(tabId), week)) / total;
};

/** Spends of tabs that are gone, dropped; desk's total stays. */
export const keepTabs = (spends: Spends, tabIds: ReadonlySet<string>): Spends =>
  new Map([...spends].filter(([id]) => id === everyTab || tabIds.has(id)));
