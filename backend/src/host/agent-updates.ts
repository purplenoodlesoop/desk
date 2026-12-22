import { execFile } from "node:child_process";
import { access, constants, realpath } from "node:fs/promises";
import type { KnownAgent } from "../agent/registry.ts";
import type { Environment } from "../gate/environment.ts";

/** An agent binary deskd keeps current, and the arguments that update it. */
export type Updatable = { readonly name: string; readonly path: string; readonly update: readonly string[] };

const day = 24 * 60 * 60 * 1000;

/** Claude Code (`claude update`) and every agent whose entry says how it updates. */
export const updatablesOf = (claude: string | undefined, agents: readonly KnownAgent[]): readonly Updatable[] => [
  ...(claude === undefined ? [] : [{ name: "Claude Code", path: claude, update: ["update"] }]),
  ...agents.flatMap((agent) =>
    agent.update === undefined || agent.path === undefined ? [] : [{ name: agent.name, path: agent.path, update: agent.update }],
  ),
];

/**
 * Whether the daily update runs now: never while the owner's work would be
 * touched (the same readiness deskd's own update waits for), and at most once
 * a day, the first time at start. A run that failed waits for the next day too.
 */
export const updateDue = (last: Date | undefined, now: Date, ready: boolean): boolean =>
  ready && (last === undefined || now.getTime() - last.getTime() >= day);

/** A binary in the Nix store cannot replace itself; its host's Nix updates it. */
export const inNixStore = (real: string): boolean => real.startsWith("/nix/store/");

export type UpdateDeps = {
  readonly ready: () => boolean;
  readonly updatables: () => Promise<readonly Updatable[]>;
  readonly run: (file: string, args: readonly string[]) => Promise<{ readonly ok: boolean; readonly out: string }>;
  readonly realpath: (file: string) => Promise<string>;
  readonly writable: (file: string) => Promise<boolean>;
  readonly log: (line: string) => void;
  readonly now: () => Date;
};

const firstLine = (text: string): string => text.trim().split("\n")[0]?.trim() ?? "";

/** Updates one agent in place, saying the versions before and after; never throws. */
export const updateOne = async (deps: UpdateDeps, target: Updatable): Promise<void> => {
  try {
    const real = await deps.realpath(target.path);
    if (inNixStore(real) || !(await deps.writable(real))) {
      deps.log(`agent update: ${target.name} skipped, ${real} cannot update itself (its host updates it)`);
      return;
    }
    const before = firstLine((await deps.run(target.path, ["--version"])).out);
    const updated = await deps.run(target.path, target.update);
    if (!updated.ok) {
      deps.log(`agent update: ${target.name} failed (tried again tomorrow): ${firstLine(updated.out)}`);
      return;
    }
    const after = firstLine((await deps.run(target.path, ["--version"])).out);
    deps.log(`agent update: ${target.name} ${before === after ? `already ${after}` : `${before} → ${after}`}`);
  } catch (error) {
    deps.log(`agent update: ${target.name} failed (tried again tomorrow): ${String(error)}`);
  }
};

/** Checks every ten minutes whether the daily update is due, and runs it. */
export const watchAgentUpdates = (deps: UpdateDeps, everyMs = 10 * 60 * 1000): void => {
  let last: Date | undefined = undefined;
  let running = false;
  const tick = async (): Promise<void> => {
    if (running || !updateDue(last, deps.now(), deps.ready())) {
      return;
    }
    running = true;
    last = deps.now();
    try {
      for (const target of await deps.updatables()) {
        await updateOne(deps, target);
      }
    } finally {
      running = false;
    }
  };
  const background = (): void => {
    tick().catch((error: unknown) => {
      deps.log(`agent update: ${String(error)}`);
    });
  };
  setTimeout(background, 60_000).unref();
  setInterval(background, everyMs).unref();
};

/** Runs a binary with deskd's environment, no shell, input closed, five minutes at most. */
export const runIn =
  (env: Environment) =>
  (file: string, args: readonly string[]): Promise<{ readonly ok: boolean; readonly out: string }> =>
    new Promise((resolve) => {
      const child = execFile(file, [...args], { env, timeout: 5 * 60 * 1000, maxBuffer: 1024 * 1024 }, (error, stdout, stderr) => {
        resolve({ ok: error === null, out: `${stdout}${stderr}` });
      });
      child.stdin?.end();
    });

export const realFile = (file: string): Promise<string> => realpath(file);

export const canWrite = async (file: string): Promise<boolean> => {
  try {
    await access(file, constants.W_OK);
    return true;
  } catch {
    return false;
  }
};
