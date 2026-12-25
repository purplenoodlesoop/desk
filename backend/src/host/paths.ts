import { homedir } from "node:os";
import { join } from "node:path";

export type Paths = {
  readonly home: string;
  readonly socket: string;
  /** Where programs in other languages reach the API over HTTP/1.1. */
  readonly programsSocket: string;
  /** Where desk-shells, which holds the shells, answers deskd. */
  readonly shellsSocket: string;
  readonly database: string;
  readonly pastes: string;
  /** Files sent from other machines. */
  readonly files: string;
  readonly images: string;
  readonly agents: string;
};

export const pathsFrom = (env: Readonly<Record<string, string | undefined>>): Paths => {
  const home = env["DESK_HOME"] ?? join(homedir(), "Library", "Application Support", "desk");
  return {
    home,
    socket: join(home, "deskd.sock"),
    programsSocket: join(home, "deskd-http.sock"),
    shellsSocket: join(home, "shells.sock"),
    database: join(home, "desk.sqlite"),
    pastes: join(home, "pastes"),
    files: join(home, "files"),
    images: join(home, "images"),
    agents: join(home, "agents.json"),
  };
};
