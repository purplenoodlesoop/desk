import { realpath } from "node:fs/promises";
import { join } from "node:path";
import { describe, type Log } from "./log.ts";

export type UpdateStep = "none" | "wait" | "restart";

/**
 * A newer deskd is installed when the stable link to the installed one leads
 * elsewhere than the running one; it takes over at the first idle moment.
 */
export const updateStep = (running: string, installed: string | undefined, idle: boolean): UpdateStep => {
  if (installed === undefined || installed === running) {
    return "none";
  }
  return idle ? "restart" : "wait";
};

export type UpdateDeps = {
  /** The stable link home-manager points at each installed deskd. */
  readonly link: string;
  /** Where the running deskd's files are. */
  readonly running: string;
  readonly idle: () => boolean;
  readonly restart: () => void;
  readonly log: Log;
};

const checkMs = 15_000;

/** Restarts deskd into a newly installed one as soon as nothing would be cut short. */
export const watchForUpdate = async (deps: UpdateDeps): Promise<void> => {
  const running = await realpath(deps.running).catch(() => deps.running);
  let announced: string | undefined = undefined;
  const check = async (): Promise<void> => {
    const installed = await realpath(join(deps.link, "lib", "deskd")).catch(() => undefined);
    const step = updateStep(running, installed, deps.idle());
    if (step !== "none" && announced !== installed) {
      announced = installed;
      deps.log(`deskd update waiting: ${installed ?? ""}; it starts at the first moment no tab is busy`);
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
