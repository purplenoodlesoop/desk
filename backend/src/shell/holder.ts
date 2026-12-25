import { create } from "@bufbuild/protobuf";
import type { ServiceImpl } from "@connectrpc/connect";
import { connectNodeAdapter } from "@connectrpc/connect-node";
import { chmod, rm } from "node:fs/promises";
import { createChannel, type Channel } from "../claude/channel.ts";
import {
  AttachResponseSchema,
  Holder,
  type AttachRequest,
  type AttachResponse,
  type OpenShell,
} from "../gen/desk/v1/holder_pb.js";
import { listener } from "../host/listen.ts";
import { describe, type Log } from "../host/log.ts";
import { openTerminal, type Terminal } from "./terminal.ts";

type Listeners = Set<Channel<AttachResponse>>;

type Held = { readonly terminal: Terminal; readonly listeners: Listeners };

const say = (what: AttachResponse["what"]): AttachResponse => create(AttachResponseSchema, { what });

/**
 * Holds shells for deskd, which comes and goes: a shell is opened by the first
 * call that asks for its tab, stays when that call ends, and is found again by
 * the next one.
 */
export const createHolder = (log: Log) => {
  const shells = new Map<string, Held>();

  const open = (spec: OpenShell): Held => {
    const listeners: Listeners = new Set();
    const tell = (what: AttachResponse["what"]): void => {
      for (const each of listeners) {
        each.push(say(what));
      }
    };
    const terminal = openTerminal(
      {
        tabId: spec.tabId,
        shell: spec.shell,
        command: spec.command === "" ? undefined : spec.command,
        cwd: spec.cwd,
        env: spec.env,
        log,
      },
      {
        output: (data) => {
          tell({ case: "output", value: data });
        },
        foreground: (name) => {
          tell({ case: "foreground", value: name });
        },
        exited: (exitCode) => {
          tell({ case: "exited", value: exitCode });
        },
      },
    );
    const held = { terminal, listeners };
    shells.set(spec.tabId, held);
    return held;
  };

  const release = (tabId: string): void => {
    const held = shells.get(tabId);
    shells.delete(tabId);
    held?.terminal.close();
    for (const each of held?.listeners ?? []) {
      each.end();
    }
  };

  const takeInput = async (first: Held, requests: AsyncIterator<AttachRequest>): Promise<void> => {
    for (let next = await requests.next(); next.done !== true; next = await requests.next()) {
      const { what } = next.value;
      if (what.case === "input") {
        first.terminal.write(what.value);
      } else if (what.case === "size") {
        first.terminal.resize(what.value.columns, what.value.rows);
      }
    }
  };

  const service: Pick<ServiceImpl<typeof Holder>, "listHeld" | "release" | "attach"> = {
    listHeld: () => ({ tabIds: [...shells.keys()] }),
    release: (request) => {
      release(request.tabId);
      return {};
    },
    async *attach(requests, context) {
      const incoming = requests[Symbol.asyncIterator]();
      const first = await incoming.next();
      if (first.done === true || first.value.what.case !== "open") {
        return;
      }
      const spec = first.value.what.value;
      const held = shells.get(spec.tabId) ?? open(spec);
      const { data, foreground, exited, exitCode } = held.terminal.read();
      const channel = createChannel<AttachResponse>();
      channel.push(say({ case: "held", value: { $typeName: "desk.v1.HeldShell", shown: data, foreground, exited, exitCode } }));
      held.listeners.add(channel);
      context.signal.addEventListener("abort", channel.end);
      takeInput(held, incoming).then(channel.end, channel.end);
      try {
        yield* channel.values;
      } finally {
        held.listeners.delete(channel);
      }
    },
  };

  return {
    service,
    holding: (): number => shells.size,
    close: (): void => {
      for (const tabId of shells.keys()) {
        release(tabId);
      }
    },
  };
};

export type HolderServer = { readonly holding: () => number; readonly close: () => void };

/** Serves a holder on a Unix socket only its own account can open. */
export const serveHolder = async (socket: string, log: Log): Promise<HolderServer> => {
  const holder = createHolder(log);
  const api = connectNodeAdapter({
    routes: (router) => {
      router.service(Holder, holder.service);
    },
    readMaxBytes: 64 * 1024 * 1024,
    writeMaxBytes: 64 * 1024 * 1024,
  });
  await rm(socket, { force: true });
  const server = listener("http2", api, () => true);
  const previous = process.umask(0o177);
  try {
    await new Promise<void>((resolve, reject) => {
      server.once("error", reject);
      server.listen(socket, () => {
        resolve();
      });
    });
  } finally {
    process.umask(previous);
  }
  await chmod(socket, 0o600);
  server.on("error", (error) => {
    log(`desk-shells: ${describe(error)}`);
  });
  return {
    holding: holder.holding,
    close: () => {
      holder.close();
      server.close();
    },
  };
};
