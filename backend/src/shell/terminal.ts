import { basename } from "node:path";
import { spawn, type IPty } from "node-pty";
import type { Environment } from "../gate/environment.ts";
import { describe, type Log } from "../host/log.ts";
import { append, contents, emptyTail } from "./tail.ts";

export type TerminalEvents = {
  readonly output: (data: Buffer) => void;
  readonly exited: (exitCode: number) => void;
  /** The program in the foreground, when it changes. */
  readonly foreground: (name: string) => void;
};

export type TerminalSpec = {
  readonly tabId: string;
  readonly shell: string;
  readonly command: string | undefined;
  readonly cwd: string;
  readonly env: Environment;
  readonly log: Log;
};

export type Terminal = {
  readonly write: (data: Uint8Array) => void;
  readonly resize: (columns: number, rows: number) => void;
  readonly read: () => { readonly data: Buffer; readonly foreground: string; readonly exited: boolean; readonly exitCode: number };
  readonly close: () => void;
};

const foregroundInterval = 1000;

export const openTerminal = (spec: TerminalSpec, events: TerminalEvents): Terminal => {
  const args = spec.command === undefined ? ["-l"] : ["-l", "-c", spec.command];
  const pty: IPty = spawn(spec.shell, args, {
    name: "xterm-256color",
    cols: 120,
    rows: 32,
    cwd: spec.cwd,
    env: { ...spec.env, TERM: "xterm-256color", COLORTERM: "truecolor", TERM_PROGRAM: "desk" },
    encoding: "utf8",
  });
  const self = {
    tail: emptyTail,
    exited: false,
    exitCode: 0,
    foreground: "",
  };
  const reportForeground = (): void => {
    if (self.exited) {
      return;
    }
    try {
      const name = basename(pty.process);
      if (name !== "" && name !== self.foreground) {
        self.foreground = name;
        events.foreground(name);
      }
    } catch (error) {
      spec.log(`shell tab ${spec.tabId}: foreground process unknown: ${describe(error)}`);
    }
  };
  const timer = setInterval(reportForeground, foregroundInterval);
  timer.unref();
  pty.onData((data) => {
    const chunk = Buffer.from(data, "utf8");
    self.tail = append(self.tail, chunk);
    events.output(chunk);
  });
  pty.onExit(({ exitCode }) => {
    self.exited = true;
    self.exitCode = exitCode;
    clearInterval(timer);
    events.exited(exitCode);
  });
  reportForeground();
  return {
    write: (data) => {
      if (!self.exited) {
        pty.write(Buffer.from(data));
      }
    },
    resize: (columns, rows) => {
      if (!self.exited && columns > 0 && rows > 0) {
        pty.resize(columns, rows);
      }
    },
    read: () => ({ data: contents(self.tail), foreground: self.foreground, exited: self.exited, exitCode: self.exitCode }),
    close: () => {
      clearInterval(timer);
      if (!self.exited) {
        pty.kill("SIGHUP");
      }
    },
  };
};
