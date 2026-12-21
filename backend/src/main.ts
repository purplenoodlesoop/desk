import { readFileSync } from "node:fs";
import { mkdir, rm } from "node:fs/promises";
import { fileURLToPath } from "node:url";
import { agentSdk } from "./claude/sdk.ts";
import { createDesk } from "./desk.ts";
import { createBus } from "./events/bus.ts";
import { cleanEnvironment } from "./gate/environment.ts";
import { createImages } from "./host/images.ts";
import { describe, log } from "./host/log.ts";
import { loginShell, readLoginEnvironment, resolveExecutable } from "./host/login-env.ts";
import { pathsFrom } from "./host/paths.ts";
import { watchForUpdate } from "./host/update.ts";
import { serve } from "./server.ts";
import { openStore } from "./state/store.ts";

const exit = (): void => {
  process.exit(0);
};

/* Where agents' commands are looked for: the file home-manager writes, read
   each time, so a new generation's agents are found without a restart. */
const agentPath = (): readonly string[] => {
  const file = process.env["DESK_AGENT_PATH_FILE"];
  const listed = ((): string | undefined => {
    try {
      return file === undefined ? undefined : readFileSync(file, "utf8");
    } catch {
      return undefined;
    }
  })();
  return (listed ?? process.env["DESK_AGENT_PATH"] ?? "")
    .trim()
    .split(":")
    .filter((dir) => dir.startsWith("/"));
};

const main = async (): Promise<void> => {
  const paths = pathsFrom(process.env);
  await mkdir(paths.home, { recursive: true, mode: 0o700 });
  const login = await readLoginEnvironment(process.env);
  if (login === undefined) {
    log("the login shell's environment could not be read; using deskd's own");
  }
  const env = cleanEnvironment(login ?? process.env);
  const shell = loginShell(login ?? process.env);
  const store = openStore(paths.database);
  const images = createImages(paths.images);
  const bus = createBus({ capacity: 20_000, byteBudget: 32 * 1024 * 1024, start: BigInt(Date.now()) * 1000n });
  const desk = createDesk({
    store,
    bus,
    sdk: agentSdk,
    env,
    agentPath,
    shell,
    claude: () => resolveExecutable("claude", env),
    images,
    paths,
    log,
    now: () => new Date(),
  });
  desk.start();
  const server = await serve(paths.socket, { desk, bus, images, log });
  log(`deskd 0.1.0 listening on ${paths.socket}`);
  const stop = (signal: string): void => {
    log(`deskd stopping on ${signal}`);
    desk.shutdown();
    server.close();
    store.close();
    rm(paths.socket, { force: true }).then(exit, exit);
  };
  process.once("SIGTERM", () => {
    stop("SIGTERM");
  });
  process.once("SIGINT", () => {
    stop("SIGINT");
  });
  const link = process.env["DESK_INSTALLED"];
  if (link !== undefined) {
    await watchForUpdate({
      link,
      running: fileURLToPath(new URL("..", import.meta.url)),
      idle: desk.idle,
      restart: () => {
        stop("a newer deskd installed");
      },
      log,
    });
  }
};

process.on("unhandledRejection", (reason) => {
  log(`unhandled rejection: ${describe(reason)}`);
});

try {
  await main();
} catch (error) {
  log(`deskd failed to start: ${describe(error)}`);
  process.exit(1);
}
