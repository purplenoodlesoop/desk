/** What a tab's session does now, for deciding whether its process may stop. */
export type SessionNow = {
  readonly id: string;
  /** Opened by a program: the owner's own sessions are never stopped. */
  readonly program: boolean;
  /** Its ticket is done, or another tab does its work. */
  readonly hidden: boolean;
  /** Its process runs, with no turn, queued message or command. */
  readonly idle: boolean;
};

/** How long a program's session keeps its process after its last turn. */
export const restAfterMs = 10 * 60 * 1000;

export type Rested = {
  readonly stop: readonly string[];
  /** Since when each idle session has been idle, for the next look. */
  readonly since: ReadonlyMap<string, number>;
};

/**
 * The sessions whose process may stop: a program's that has been idle for a
 * while, and a hidden one's at once. The conversation stays, and the next
 * message starts the process again, so that finished and waiting tickets do not
 * each hold half a gigabyte.
 */
export const toRest = (tabs: readonly SessionNow[], before: ReadonlyMap<string, number>, now: number): Rested => {
  const idle = tabs.filter((tab) => tab.program && tab.idle).map((tab) => ({ ...tab, from: before.get(tab.id) ?? now }));
  const [stop, wait] = [idle.filter((tab) => tab.hidden || now - tab.from >= restAfterMs), idle.filter((tab) => !tab.hidden && now - tab.from < restAfterMs)];
  return { stop: stop.map((tab) => tab.id), since: new Map(wait.map((tab) => [tab.id, tab.from])) };
};
