import { execFile, type ExecFileOptions } from "node:child_process";

export type Ran = { readonly ok: boolean; readonly stdout: string };

export const runFile = (file: string, args: readonly string[], options: ExecFileOptions): Promise<Ran> =>
  new Promise((resolve) => {
    execFile(file, args, { ...options, encoding: "utf8" }, (error, stdout) => {
      resolve({ ok: error === null, stdout });
    });
  });
