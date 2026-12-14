import type { Environment } from "../gate/environment.ts";
import { runFile } from "./run.ts";

export const readAuthStatus = async (claude: string, env: Environment, cwd: string): Promise<string> =>
  (await runFile(claude, ["auth", "status", "--json"], { env, cwd, timeout: 30_000 })).stdout;
