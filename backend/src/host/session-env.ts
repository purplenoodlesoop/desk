import { z } from "zod";
import { isScrubbed } from "../gate/environment.ts";
import type { Log } from "./log.ts";

/* Variables the host gives every session on top of the login shell's:
   DESK_SESSION_ENV is a JSON object of names and values, DESK_SESSION_SECRETS
   a JSON object of names and the files their values are read from, so a
   secret never sits in a unit or an argument. A name the gate removes (an API
   key, a provider switch) is never let back in this way. */
const textMap = z.record(z.string(), z.string());

export const sessionEnvironment = (
  env: Readonly<Record<string, string | undefined>>,
  readSecret: (file: string) => string | undefined,
  log: Log,
): Record<string, string> => {
  const object = (name: string): Readonly<Record<string, string>> => {
    try {
      const parsed = textMap.safeParse(JSON.parse(env[name] ?? "{}"));
      if (parsed.success) {
        return parsed.data;
      }
    } catch {
      /* Reported below. */
    }
    log(`deskd: ${name} is not a JSON object of text`);
    return {};
  };
  const plain = Object.entries(object("DESK_SESSION_ENV"));
  const secrets = Object.entries(object("DESK_SESSION_SECRETS")).flatMap(([key, file]) => {
    const value = readSecret(file);
    return value === undefined ? [] : [[key, value] as const];
  });
  return Object.fromEntries([...plain, ...secrets].filter(([key]) => !isScrubbed(key)));
};

