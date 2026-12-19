import type { Run } from "../claude/runs.ts";

/** A process as `ps -axo pid=,ppid=,etime=,command=` lists it. */
export type Proc = { readonly pid: number; readonly ppid: number; readonly seconds: number; readonly command: string };

/* Elapsed time in ps's [[dd-]hh:]mm:ss form, in seconds. */
const secondsOf = (elapsed: string): number => {
  const [days, clock] = elapsed.includes("-") ? elapsed.split("-") : ["0", elapsed];
  const parts = (clock ?? "").split(":").map(Number);
  const [hours, minutes, seconds] = parts.length === 3 ? parts : [0, ...parts];
  return Number(days) * 86_400 + (hours ?? 0) * 3600 + (minutes ?? 0) * 60 + (seconds ?? 0);
};

const row = /^\s*(?<pid>\d+)\s+(?<ppid>\d+)\s+(?<elapsed>[\d:-]+)\s+(?<command>.+)$/u;

export const parsePs = (text: string): readonly Proc[] =>
  text.split("\n").flatMap((line) => {
    const found = row.exec(line)?.groups;
    return found === undefined
      ? []
      : [{ pid: Number(found["pid"]), ppid: Number(found["ppid"]), seconds: secondsOf(found["elapsed"] ?? "0"), command: found["command"] ?? "" }];
  });

/* A command an agent runs reaches the system as a shell given it with -c. */
const shellRun = /^(?:\S*\/)?(?:ba|z|da|k)?sh\s+-[a-z]*c\s+(?<command>.+)$/u;

/**
 * The commands running under an agent's process: the outermost shell
 * invocations among its descendants. An agent need not report the commands
 * it leaves running in the background; the process tree shows them anyway.
 */
export const commandsUnder = (procs: readonly Proc[], root: number, now: Date): readonly Run[] => {
  const children = new Map<number, Proc[]>();
  for (const proc of procs) {
    children.set(proc.ppid, [...(children.get(proc.ppid) ?? []), proc]);
  }
  const found: Run[] = [];
  const walk = (pid: number): void => {
    for (const child of children.get(pid) ?? []) {
      const command = shellRun.exec(child.command)?.groups?.["command"];
      if (command === undefined) {
        walk(child.pid);
      } else {
        found.push(runOf(child, command, now));
      }
    }
  };
  walk(root);
  return found;
};

/** Every process under `pid`, deepest first, then `pid` itself: what stopping it ends. */
export const treeOf = (procs: readonly Proc[], pid: number): readonly number[] => {
  const below = procs.filter((proc) => proc.ppid === pid).flatMap((proc) => treeOf(procs, proc.pid));
  return [...below, pid];
};

const runOf = (proc: Proc, command: string, now: Date): Run => ({
  id: `proc:${proc.pid}`,
  toolUseId: "",
  kind: "shell",
  description: command,
  agentType: "",
  command,
  background: true,
  status: "running",
  startedAt: new Date(now.getTime() - proc.seconds * 1000),
  endedAt: undefined,
  tokens: 0,
  toolUses: 0,
  lastTool: "",
  lastSummary: "",
  summary: "",
  error: "",
  parentId: "",
  outputFile: "",
});
