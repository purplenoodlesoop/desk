import type { Environment } from "../gate/environment.ts";
import { runFile, type Ran } from "./run.ts";

export const readAuthStatus = (claude: string, env: Environment, cwd: string): Promise<Ran> =>
  runFile(claude, ["auth", "status", "--json"], { env, cwd, timeout: 30_000 });
