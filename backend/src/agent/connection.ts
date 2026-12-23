import { spawn } from "node:child_process";
import { Readable, Writable } from "node:stream";
import {
  client,
  ndJsonStream,
  type ClientContext,
  type RequestPermissionRequest,
  type RequestPermissionResponse,
  type SessionNotification,
} from "@agentclientprotocol/sdk";
import type { Environment } from "../gate/environment.ts";

export type Launch = {
  readonly path: string;
  readonly args: readonly string[];
  readonly cwd: string;
  readonly env: Environment;
};

export type ConnectionHandlers = {
  readonly update: (notification: SessionNotification) => void;
  /** What Kiro tells of its session beside the protocol. */
  readonly metadata: (params: unknown) => void;
  readonly permission: (request: RequestPermissionRequest, signal: AbortSignal) => Promise<RequestPermissionResponse>;
  readonly stderr: (text: string) => void;
  readonly ended: (why: string) => void;
};

export type AgentLink = {
  readonly agent: ClientContext;
  readonly close: () => void;
  /** The agent's process, under which the commands it runs appear. */
  readonly pid: number | undefined;
};

const stderrKept = 500;

export const connectAgent = (launch: Launch, handlers: ConnectionHandlers): AgentLink => {
  const child = spawn(launch.path, [...launch.args], {
    cwd: launch.cwd,
    env: { ...launch.env },
    stdio: ["pipe", "pipe", "pipe"],
  });
  const state = { ended: false };
  const end = (why: string): void => {
    if (!state.ended) {
      state.ended = true;
      handlers.ended(why);
    }
  };
  child.stderr.setEncoding("utf8");
  child.stderr.on("data", (text: string) => {
    handlers.stderr(text.trim().slice(0, stderrKept));
  });
  const connection = client({ name: "desk" })
    .onNotification("session/update", ({ params }) => {
      handlers.update(params);
    })
    .onNotification(
      "_kiro.dev/metadata",
      (params: unknown) => params,
      ({ params }) => {
        handlers.metadata(params);
      },
    )
    .onRequest("session/request_permission", ({ params, signal }) => handlers.permission(params, signal))
    .connect(ndJsonStream(Writable.toWeb(child.stdin), Readable.toWeb(child.stdout)));
  child.on("error", (error) => {
    connection.close(error);
    end(error.message);
  });
  child.on("exit", (code, signal) => {
    connection.close();
    end(signal === null ? `exited with code ${String(code)}` : `stopped by ${signal}`);
  });
  connection.closed.then(
    () => {
      end("closed the connection");
    },
    () => {
      end("closed the connection");
    },
  );
  return {
    agent: connection.agent,
    pid: child.pid,
    close: () => {
      state.ended = true;
      connection.close();
      child.kill();
    },
  };
};
