import type { ConnectRouter } from "@connectrpc/connect";
import { connectNodeAdapter } from "@connectrpc/connect-node";
import { chmod, rm } from "node:fs/promises";
import { createServer, type Http2Server } from "node:http2";
import type { Desk } from "./desk.ts";
import type { Bus } from "./events/bus.ts";
import { Claude } from "./gen/desk/v1/claude_pb.js";
import { Events } from "./gen/desk/v1/events_pb.js";
import { Shell } from "./gen/desk/v1/shell_pb.js";
import { Status } from "./gen/desk/v1/status_pb.js";
import { Tabs } from "./gen/desk/v1/tabs_pb.js";
import { Workspace } from "./gen/desk/v1/workspace_pb.js";
import type { Images } from "./host/images.ts";
import type { Log } from "./host/log.ts";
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

export const serve = async (socket: string, deps: ServerDeps): Promise<Http2Server> => {
  await rm(socket, { force: true });
  const server = createServer(
    connectNodeAdapter({
      routes: routes(deps),
      interceptors: [refusals(deps.log)],
      readMaxBytes: 64 * 1024 * 1024,
      writeMaxBytes: 64 * 1024 * 1024,
    }),
  );
  const previous = process.umask(0o177);
  try {
    await new Promise<void>((resolve, reject) => {
      server.once("error", reject);
      server.listen(socket, () => {
        server.off("error", reject);
        resolve();
      });
    });
  } finally {
    process.umask(previous);
  }
  await chmod(socket, 0o600);
  return server;
};
