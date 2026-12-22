import { create } from "@bufbuild/protobuf";
import { createClient, type Client } from "@connectrpc/connect";
import { createGrpcTransport } from "@connectrpc/connect-node";
import { connect } from "node:net";
import { setTimeout as delay } from "node:timers/promises";
import { createChannel } from "../claude/channel.ts";
import { AttachRequestSchema, Holder, type AttachRequest } from "../gen/desk/v1/holder_pb.js";
import { describe, type Log } from "../host/log.ts";
import { append, contents, emptyTail } from "./tail.ts";
import type { TerminalEvents, TerminalSpec } from "./terminal.ts";

/** A tab's shell as deskd has it: held elsewhere, mirrored here. */
export type HeldTerminal = {
  readonly write: (data: Uint8Array) => void;
  readonly resize: (columns: number, rows: number) => void;
  /** Settles once what the shell has shown so far is known. */
  readonly ready: Promise<unknown>;
  readonly read: () => { readonly data: Buffer; readonly exited: boolean; readonly exitCode: number };
  /** Lets go of it; the shell stays held. */
  readonly detach: () => void;
  /** Ends the shell. */
  readonly close: () => void;
};

export type Shells = {
  readonly attach: (spec: Omit<TerminalSpec, "log">, events: TerminalEvents) => HeldTerminal;
  /** Ends every shell held for a tab that is no longer there. */
  readonly keepOnly: (there: (tabId: string) => boolean) => Promise<void>;
};

export type ShellsDeps = {
  readonly socket: string;
  /** Starts a holder on that socket, when none answers. */
  readonly start: () => void;
  readonly log: Log;
};

const startupMs = 10_000;

const askMs = 1000;

const leaveMs = 1000;

/* A call may ask for its input's iterator again once it is cut, which a
   stream already being read refuses and a generator allows. */
async function* once<T>(values: AsyncIterable<T>): AsyncGenerator<T> {
  yield* values;
}

const ask = (what: AttachRequest["what"]): AttachRequest => create(AttachRequestSchema, { what });

/** The shells of deskd's tabs, held by desk-shells, a process of their own. */
export const createShells = (deps: ShellsDeps): Shells => {
  const holder: Client<typeof Holder> = createClient(
    Holder,
    createGrpcTransport({
      baseUrl: "http://desk-shells",
      nodeOptions: { createConnection: () => connect({ path: deps.socket }) },
      readMaxBytes: 64 * 1024 * 1024,
      writeMaxBytes: 64 * 1024 * 1024,
    }),
  );
  const self: { answering: Promise<unknown> | undefined } = { answering: undefined };

  const answers = (): Promise<boolean> =>
    holder.listHeld({}, { timeoutMs: askMs }).then(
      () => true,
      () => false,
    );

  const reach = async (): Promise<void> => {
    if (await answers()) {
      return;
    }
    deps.start();
    const until = Date.now() + startupMs;
    while (Date.now() < until) {
      if (await answers()) {
        return;
      }
      await delay(50);
    }
    throw new Error("desk-shells does not answer");
  };

  /* One look at a time: tabs opened together start one holder, not several. */
  const reached = async (): Promise<void> => {
    self.answering ??= reach().finally(() => {
      self.answering = undefined;
    });
    await self.answering;
  };

  const attach: Shells["attach"] = (spec, events) => {
    const requests = createChannel<AttachRequest>();
    const leaving = new AbortController();
    const mirror = { tail: emptyTail, exited: false, exitCode: 0, left: false };
    const known = Promise.withResolvers<true>();
    const exited = (exitCode: number): void => {
      if (!mirror.exited) {
        mirror.exited = true;
        mirror.exitCode = exitCode;
        events.exited(exitCode);
      }
    };
    /* First in line, so whatever is typed before the shell is there waits
       behind its opening. */
    requests.push(
      ask({
        case: "open",
        value: {
          $typeName: "desk.v1.OpenShell",
          tabId: spec.tabId,
          shell: spec.shell,
          command: spec.command ?? "",
          cwd: spec.cwd,
          env: { ...spec.env },
        },
      }),
    );
    const follow = async (): Promise<void> => {
      await reached();
      for await (const { what } of holder.attach(once(requests.values), { signal: leaving.signal })) {
        switch (what.case) {
          case "held": {
            mirror.tail = append(emptyTail, Buffer.from(what.value.shown));
            if (what.value.foreground !== "") {
              events.foreground(what.value.foreground);
            }
            if (what.value.exited) {
              exited(what.value.exitCode);
            }
            known.resolve(true);
            break;
          }
          case "output": {
            const chunk = Buffer.from(what.value);
            mirror.tail = append(mirror.tail, chunk);
            events.output(chunk);
            break;
          }
          case "foreground": {
            events.foreground(what.value);
            break;
          }
          case "exited": {
            exited(what.value);
            break;
          }
          case undefined: {
            break;
          }
        }
      }
    };
    const gone = (why: string): void => {
      known.resolve(true);
      requests.end();
      if (!mirror.left && !mirror.exited) {
        deps.log(`shell tab ${spec.tabId}: lost: ${why}`);
        exited(-1);
      }
    };
    const done = follow().then(
      () => {
        gone("desk-shells ended it");
      },
      (error: unknown) => {
        gone(describe(error));
      },
    );
    const detach = (): void => {
      /* What was typed last still arrives: the call ends with its input, and
         is cut only if it does not. */
      mirror.left = true;
      requests.end();
      setTimeout(() => {
        leaving.abort();
      }, leaveMs).unref();
    };
    return {
      write: (data) => {
        requests.push(ask({ case: "input", value: Uint8Array.from(data) }));
      },
      resize: (columns, rows) => {
        requests.push(ask({ case: "size", value: { $typeName: "desk.v1.TerminalSize", columns, rows } }));
      },
      ready: known.promise,
      read: () => ({ data: contents(mirror.tail), exited: mirror.exited, exitCode: mirror.exitCode }),
      detach,
      close: () => {
        /* After the call, so a tab closed while its shell opens leaves none. */
        detach();
        done
          .then(() => holder.release({ tabId: spec.tabId }))
          .catch((error: unknown) => {
            deps.log(`shell tab ${spec.tabId}: not ended: ${describe(error)}`);
          });
      },
    };
  };

  return {
    attach,
    keepOnly: async (there) => {
      if (!(await answers())) {
        return;
      }
      const { tabIds } = await holder.listHeld({});
      await Promise.all(tabIds.filter((tabId) => !there(tabId)).map((tabId) => holder.release({ tabId })));
    },
  };
};
