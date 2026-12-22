/* The desk-shells process: holds the shells of deskd's tabs, so they outlive deskd. deskd
   starts it where a child outlives its parent (a Mac); on NixOS it is a unit
   of its own, since stopping deskd's would end everything deskd started. */
import { mkdir, realpath } from "node:fs/promises";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import { describe, log } from "../host/log.ts";
import { pathsFrom } from "../host/paths.ts";
import { serveHolder } from "./holder.ts";

const checkMs = 60_000;

const main = async (): Promise<void> => {
  const paths = pathsFrom(process.env);
  await mkdir(paths.home, { recursive: true, mode: 0o700 });
  const server = await serveHolder(paths.shellsSocket, log);
  log(`desk-shells listening on ${paths.shellsSocket}`);
  const stop = (why: string): void => {
    log(`desk-shells stopping: ${why}`);
    server.close();
    process.exit(0);
  };
  process.once("SIGTERM", () => {
    stop("SIGTERM");
  });
  process.once("SIGINT", () => {
    stop("SIGINT");
  });
  /* A newer one takes its place only when it holds nothing. */
  const link = process.env["DESK_INSTALLED"];
  if (link !== undefined) {
    const running = await realpath(fileURLToPath(new URL("../..", import.meta.url)));
    setInterval(() => {
      realpath(join(link, "lib", "deskd")).then(
        (installed) => {
          if (installed !== running && server.holding() === 0) {
            stop("a newer one is installed and no shell is open");
          }
        },
        () => undefined,
      );
    }, checkMs).unref();
  }
};

try {
  await main();
} catch (error) {
  log(`desk-shells failed to start: ${describe(error)}`);
  process.exit(1);
}
