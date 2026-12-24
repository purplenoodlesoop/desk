import { realpath } from "node:fs/promises";
import { join } from "node:path";
import type { Tab } from "../layout/workspace.ts";
import { describe, type Log } from "./log.ts";

export type UpdateStep = "none" | "wait" | "restart";

/** What one tab means for an update: whether a program is done with it, whether
    its turn or a background command runs, whether it waits on the owner. */
export type TabActivity = { readonly finished: boolean; readonly working: boolean; readonly commands: boolean; readonly waiting: boolean };

/** A tab a program opened: it carries the program's `source` label. */
export const byProgram = (tab: Pick<Tab, "labels">): boolean => (tab.labels?.["source"] ?? "") !== "";

/**
 * Whether deskd may stop for a newer one now: no tab waits on the owner, and
 * none is busy, a program's as little as the owner's. A program's turn would be
 * carried on after the restart, but what it ran is lost: on 2026-12-24 an
 * update ended a test run of 20 minutes. Only what a finished session of a
 * program's left running does not count. Shells don't either: they are held
 * outside deskd and run on through its restart (shell/holder.ts).
 */
export const mayUpdate = (tabs: readonly TabActivity[]): boolean =>
  tabs.every((tab) => !tab.waiting && !tab.working && (tab.finished || !tab.commands));

/** What a session is told when deskd stopped during its turn. */
export const resumeText =
  "deskd was restarted while this turn was running, which cut it short. Carry on from where you stopped.";

/**
 * The sessions whose turn was running when deskd last stopped, the owner's as
 * much as a program's: an update never cuts a turn, but a restart
 * the owner allowed (a switch, a stop) does, and that turn carries on too
 * (the owner, 2026-12-21, whose session was left cut).
 */
export const toResume = (tabs: readonly Tab[]): readonly string[] =>
  tabs
    .filter(
      (tab) =>
        (tab.binding.kind === "claude" || tab.binding.kind === "agent") &&
        tab.binding.running &&
        // A finished ticket's session (hidden) has nothing left to carry on.
        (tab.labels?.["hidden"] ?? "") === "",
    )
    .map((tab) => tab.id);

/**
 * A newer deskd is installed when the stable link to the installed one leads
 * elsewhere than the running one; it takes over as soon as `mayUpdate` allows.
 */
export const updateStep = (running: string, installed: string | undefined, ready: boolean): UpdateStep => {
  if (installed === undefined || installed === running) {
    return "none";
  }
  return ready ? "restart" : "wait";
};

export type UpdateDeps = {
  /** The stable link home-manager points at each installed deskd. */
  readonly link: string;
  /** Where the running deskd's files are. */
  readonly running: string;
  /** Whether deskd may stop now (`mayUpdate` over its tabs). */
  readonly ready: () => boolean;
  readonly restart: () => void;
  readonly log: Log;
};

const checkMs = 15_000;

/** Restarts deskd into a newly installed one as soon as no work would be cut short. */
export const watchForUpdate = async (deps: UpdateDeps): Promise<void> => {
  const running = await realpath(deps.running).catch(() => deps.running);
  let announced: string | undefined = undefined;
  const check = async (): Promise<void> => {
    const installed = await realpath(join(deps.link, "lib", "deskd")).catch(() => undefined);
    const step = updateStep(running, installed, deps.ready());
    if (step !== "none" && announced !== installed) {
      announced = installed;
      deps.log(`deskd update waiting: ${installed ?? ""}; it starts once no tab is busy`);
    }
    if (step === "restart") {
      deps.log(`deskd restarting into ${installed ?? ""}`);
      deps.restart();
    }
  };
  setInterval(() => {
    check().catch((error: unknown) => {
      deps.log(`deskd update check failed: ${describe(error)}`);
    });
  }, checkMs).unref();
};
