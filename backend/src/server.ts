import type { ConnectRouter } from "@connectrpc/connect";
import { connectNodeAdapter } from "@connectrpc/connect-node";
import { chmod, rm } from "node:fs/promises";
import type { Server } from "node:net";
import { emojiPath, serveEmoji } from "./host/emoji.ts";
import { isPeer, listener } from "./host/listen.ts";
import type { Desk } from "./desk.ts";
import type { Bus } from "./events/bus.ts";
import { Claude } from "./gen/desk/v1/claude_pb.js";
import { Events } from "./gen/desk/v1/events_pb.js";
import { Shell } from "./gen/desk/v1/shell_pb.js";
import { Status } from "./gen/desk/v1/status_pb.js";
import { Tabs } from "./gen/desk/v1/tabs_pb.js";
import { Workspace } from "./gen/desk/v1/workspace_pb.js";
import type { Images } from "./host/images.ts";
import { describe, type Log } from "./host/log.ts";
import { claudeService } from "./rpc/claude.ts";
import { refusals } from "./rpc/errors.ts";
import { eventsService } from "./rpc/events.ts";
import { shellService } from "./rpc/shell.ts";
import { statusService } from "./rpc/status.ts";
import { tabsService } from "./rpc/tabs.ts";
import { workspaceService } from "./rpc/workspace.ts";

export type ServerDeps = {
  readonly desk: Desk;
  readonly bus: Bus;
  readonly images: Images;
  readonly log: Log;
  /** The Mac's emoji font for the phone, made on first ask; absent elsewhere. */
  readonly emoji?: () => Promise<string | undefined>;
};

const routes =
  (deps: ServerDeps) =>
  (router: ConnectRouter): void => {
    router.service(Workspace, workspaceService(deps.desk));
    router.service(Tabs, tabsService(deps.desk));
    router.service(Claude, claudeService(deps.desk, deps.images));
    router.service(Shell, shellService(deps.desk));
    router.service(Status, statusService(deps.desk));
    router.service(Events, eventsService(deps.bus));
  };

export type Island = {
  readonly host: string;
  readonly port: number;
  /** The island addresses served; every other peer is refused. */
  readonly peers: ReadonlySet<string>;
};

export type Served = { readonly close: () => void };

const retryMs = 15_000;

const listening = (server: Server, listen: (done: () => void) => void): Promise<void> =>
  new Promise<void>((resolve, reject) => {
    server.once("error", reject);
    listen(() => {
      server.off("error", reject);
      resolve();
    });
  });

/**
 * Serves the app over HTTP/2 and programs over HTTP/1.1: on the Unix sockets
 * [sockets] names, and on the island address when one is given (HTTP/1.1 on
 * the next port), there only to the peers listed. The island address may not
 * exist yet when deskd starts (the network comes up after it), so binding it
 * is tried again until it works.
 */
export const serve = async (sockets: { readonly app: string; readonly programs: string }, deps: ServerDeps, island?: Island): Promise<Served> => {
  const api = connectNodeAdapter({
    routes: routes(deps),
    interceptors: [refusals(deps.log)],
    readMaxBytes: 64 * 1024 * 1024,
    writeMaxBytes: 64 * 1024 * 1024,
  });
  // One plain path beside the API: the Mac's emoji font, for the phone.
  const { emoji } = deps;
  const handler: typeof api = (request, response) => {
    if (
      emoji !== undefined &&
      !("stream" in request) &&
      !("stream" in response) &&
      (request.method === "GET" || request.method === "HEAD") &&
      request.url?.split("?")[0] === emojiPath
    ) {
      serveEmoji(request, response, emoji).catch((error: unknown) => {
        deps.log(`emoji: ${describe(error)}`);
      });
      return;
    }
    api(request, response);
  };
  const servers: Server[] = [];
  for (const [protocol, path] of [
    ["http2", sockets.app],
    ["http1", sockets.programs],
  ] as const) {
    await rm(path, { force: true });
    const local = listener(protocol, handler, () => true);
    const previous = process.umask(0o177);
    try {
      await listening(local, (done) => {
        local.listen(path, done);
      });
    } finally {
      process.umask(previous);
    }
    await chmod(path, 0o600);
    servers.push(local);
  }
  let stopped = false;
  const bind = (protocol: "http2" | "http1", host: string, port: number, peers: ReadonlySet<string>): void => {
    if (stopped) {
      return;
    }
    const remote = listener(protocol, handler, (peer) => isPeer(peers, peer.remoteAddress));
    listening(remote, (done) => {
      remote.listen(port, host, done);
    }).then(
      () => {
        servers.push(remote);
        deps.log(`deskd also listening on ${host}:${String(port)} (${protocol}) for ${[...peers].join(", ")}`);
      },
      (error: unknown) => {
        deps.log(`deskd could not listen on ${host}:${String(port)} yet: ${describe(error)}`);
        setTimeout(() => {
          bind(protocol, host, port, peers);
        }, retryMs).unref();
      },
    );
  };
  if (island !== undefined) {
    bind("http2", island.host, island.port, island.peers);
    bind("http1", island.host, island.port + 1, island.peers);
  }
  return {
    close: () => {
      stopped = true;
      for (const server of servers) {
        server.close();
      }
    },
  };
};
