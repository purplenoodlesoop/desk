import { execFile, type ExecFileOptions } from "node:child_process";

export type Ran = {
  readonly ok: boolean;
  readonly stdout: string;
  /** Why the run failed, in a line: the exit code or signal and the first line of its error output. */
  readonly failure: string | undefined;
};

const firstLine = (text: string): string => text.trim().split("\n")[0]?.slice(0, 160) ?? "";

export const runFile = (file: string, args: readonly string[], options: ExecFileOptions): Promise<Ran> =>
  new Promise((resolve) => {
    execFile(file, args, { ...options, encoding: "utf8" }, (error, stdout, stderr) => {
      if (error === null) {
        resolve({ ok: true, stdout, failure: undefined });
        return;
      }
      const how = ((): string => {
        if (error.killed === true) {
          return "timed out";
        }
        if (typeof error.code === "number") {
          return `exit ${error.code}`;
        }
        return error.signal ?? error.message;
      })();
      const said = firstLine(stderr);
      resolve({ ok: false, stdout, failure: said === "" ? how : `${how}: ${said}` });
    });
  });
