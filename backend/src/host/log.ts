export type Log = (line: string) => void;

export const log: Log = (line) => {
  process.stderr.write(`${new Date().toISOString()} ${line}\n`);
};

export const describe = (error: unknown): string => (error instanceof Error ? error.message : String(error));
