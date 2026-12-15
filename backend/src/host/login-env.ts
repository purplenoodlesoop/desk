import { constants } from "node:fs";
import { access } from "node:fs/promises";
import { userInfo } from "node:os";
import { delimiter, join } from "node:path";
import { runFile } from "./run.ts";

const marker = "__DESK_LOGIN_ENVIRONMENT__";

const parse = (output: string): Readonly<Record<string, string>> | undefined => {
  const start = output.indexOf(`${marker}\0`);
  if (start === -1) {
    return undefined;
  }
  return Object.fromEntries(
    output
      .slice(start + marker.length + 1)
      .split("\0")
      .flatMap((entry) => {
        const equals = entry.indexOf("=");
        return equals <= 0 ? [] : [[entry.slice(0, equals), entry.slice(equals + 1)]];
      }),
  );
};

const accountShell = (): string | undefined => {
  try {
    return userInfo().shell ?? undefined;
  } catch {
    return undefined;
  }
};

export const loginShell = (env: Readonly<Record<string, string | undefined>>): string =>
  env["SHELL"] ?? accountShell() ?? "/bin/zsh";

export const readLoginEnvironment = async (
  env: Readonly<Record<string, string | undefined>>,
): Promise<Readonly<Record<string, string>> | undefined> => {
  const ran = await runFile(loginShell(env), ["-l", "-i", "-c", `printf '%s\\0' ${marker}; exec /usr/bin/env -0`], {
    timeout: 15_000,
    maxBuffer: 16 * 1024 * 1024,
  });
  return ran.ok ? parse(ran.stdout) : undefined;
};

export const executable = async (file: string): Promise<boolean> => {
  try {
    await access(file, constants.X_OK);
    return true;
  } catch {
    return false;
  }
};

export const resolveExecutable = async (
  name: string,
  env: Readonly<Record<string, string>>,
): Promise<string | undefined> => {
  const candidates = (env["PATH"] ?? "").split(delimiter).filter((dir) => dir.startsWith("/")).map((dir) => join(dir, name));
  const found = await Promise.all(candidates.map(async (file) => ((await executable(file)) ? file : undefined)));
  return found.find((file) => file !== undefined);
};
