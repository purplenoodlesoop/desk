import { spawn } from "node:child_process";
import { setTimeout as delay } from "node:timers/promises";
import { readFileSync } from "node:fs";
import { mkdir, rm } from "node:fs/promises";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import { agentSdk } from "./claude/sdk.ts";
import { createDesk } from "./desk.ts";
import { createBus } from "./events/bus.ts";
import { cleanEnvironment } from "./gate/environment.ts";
import { emojiCopier, systemEmojiFont } from "./host/emoji.ts";
import { sessionEnvironment } from "./host/session-env.ts";
import { createImages } from "./host/images.ts";
import { describe, log } from "./host/log.ts";
import { loginShell, readLoginEnvironment, resolveExecutable } from "./host/login-env.ts";
import { canWrite, realFile, runIn, updatablesOf, watchAgentUpdates } from "./host/agent-updates.ts";
import { claudeDefaultsOf } from "./host/models.ts";
import { pathsFrom } from "./host/paths.ts";
import { watchForUpdate } from "./host/update.ts";
import { serve, type Island } from "./server.ts";
import { createShells } from "./shell/shells.ts";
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

const readSecret = (file: string | undefined): string | undefined => {
  if (file === undefined) {
    return undefined;
  }
  try {
    const secret = readFileSync(file, "utf8").trim();
    return secret === "" ? undefined : secret;
  } catch {
    log(`deskd could not read ${file}`);
    return undefined;
  }
};

/* The island address deskd serves other machines on, and which peers: both
   come from the host (DESK_LISTEN as host:port, DESK_PEERS as a comma list). */
const islandOf = (env: NodeJS.ProcessEnv): Island | undefined => {
  const listen = env["DESK_LISTEN"];
  const at = listen?.lastIndexOf(":") ?? -1;
  if (listen === undefined || at <= 0) {
    return undefined;
  }
  const port = Number(listen.slice(at + 1));
  const peers = new Set((env["DESK_PEERS"] ?? "").split(",").map((peer) => peer.trim()).filter((peer) => peer !== ""));
  return Number.isInteger(port) && port > 0 && peers.size > 0 ? { host: listen.slice(0, at), port, peers } : undefined;
};

/* Starts desk-shells in a session of its own, so it stays when deskd stops;
   where it is a unit of its own (NixOS), its host does. */
const startHolder = (): void => {
  if (process.env["DESK_SHELLS"] === "unit") {
    return;
  }
  const holder = spawn(process.execPath, [fileURLToPath(new URL("shell/main.ts", import.meta.url))], {
    detached: true,
    stdio: ["ignore", "inherit", "inherit"],
  });
  holder.on("error", (error) => {
    log(`desk-shells did not start: ${describe(error)}`);
  });
  holder.unref();
};

const main = async (): Promise<void> => {
  const paths = pathsFrom(process.env);
  await mkdir(paths.home, { recursive: true, mode: 0o700 });
  const login = await readLoginEnvironment(process.env);
  if (login === undefined) {
    log("the login shell's environment could not be read; using deskd's own");
  }
  const ownToken = readSecret(process.env["DESK_CLAUDE_TOKEN_FILE"]);
  const configDir = process.env["DESK_CLAUDE_CONFIG_DIR"];
  /* Claude's own settings and sign-in, when the host gives deskd its own: a
     config directory and a subscription token from a file, never from an
     argument. Added after the environment is cleaned, which removes every
     other way a token could come in. */
  const env = {
    ...cleanEnvironment(login ?? process.env),
    ...sessionEnvironment(process.env, readSecret, log),
    ...(configDir === undefined ? {} : { CLAUDE_CONFIG_DIR: configDir }),
    ...(ownToken === undefined ? {} : { CLAUDE_CODE_OAUTH_TOKEN: ownToken }),
  };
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
    shells: createShells({ socket: paths.shellsSocket, start: startHolder, log }),
    claude: () => resolveExecutable("claude", env),
    ownToken: ownToken !== undefined,
    images,
    paths,
    log,
    now: () => new Date(),
    claudeDefaults: claudeDefaultsOf(process.env),
  });
  desk.start();
  /* Claude Code and the agents that update themselves are kept current, once
     a day, never while the owner's work would be touched. */
  watchAgentUpdates({
    ready: desk.updateReady,
    updatables: async () => updatablesOf(await resolveExecutable("claude", env), desk.agents()),
    run: runIn(env),
    realpath: realFile,
    writable: canWrite,
    log,
    now: () => new Date(),
  });
  /* A program's turn cut short by the last stop carries on before deskd
     answers anyone, so a program reading its tabs finds them busy again. */
  await Promise.race([desk.resumeInterrupted(), delay(30_000)]);
  const emoji = emojiCopier(
    {
      font: process.platform === "darwin" ? systemEmojiFont : undefined,
      tool: process.env["DESK_EMOJI_TOOL"],
      copy: join(paths.home, "emoji", "apple-96.ttf"),
    },
    log,
  );
  const server = await serve({ app: paths.socket, programs: paths.programsSocket }, { desk, bus, images, log, emoji }, islandOf(process.env));
  log(`deskd 0.1.0 listening on ${paths.socket}`);
  const stop = (signal: string): void => {
    log(`deskd stopping on ${signal}`);
    desk.shutdown();
    server.close();
    store.close();
    Promise.all([rm(paths.socket, { force: true }), rm(paths.programsSocket, { force: true })]).then(exit, exit);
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
      ready: desk.updateReady,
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
