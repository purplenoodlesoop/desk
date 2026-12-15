export type RunKind = "agent" | "shell" | "monitor" | "workflow" | "other";

export type RunStatus = "running" | "completed" | "failed" | "stopped";

export type Run = {
  readonly id: string;
  readonly toolUseId: string;
  readonly kind: RunKind;
  readonly description: string;
  readonly agentType: string;
  readonly command: string;
  readonly background: boolean;
  readonly status: RunStatus;
  readonly startedAt: Date;
  readonly endedAt: Date | undefined;
  readonly tokens: number;
  readonly toolUses: number;
  readonly lastTool: string;
  readonly lastSummary: string;
  readonly summary: string;
  readonly error: string;
  readonly parentId: string;
  readonly outputFile: string;
};

export type Runs = readonly Run[];

export type Usage = { readonly total_tokens: number; readonly tool_uses: number };

export type Started = {
  readonly task_id: string;
  readonly tool_use_id?: string | undefined;
  readonly description: string;
  readonly subagent_type?: string | undefined;
  readonly is_backgrounded?: boolean | undefined;
  readonly parent_task_id?: string | undefined;
  readonly task_type?: string | undefined;
  readonly ambient?: boolean | undefined;
};

export type Progressed = {
  readonly task_id: string;
  readonly description: string;
  readonly subagent_type?: string | undefined;
  readonly usage: Usage;
  readonly last_tool_name?: string | undefined;
  readonly summary?: string | undefined;
};

export type Patch = {
  readonly status?: "pending" | "running" | "completed" | "failed" | "killed" | "paused" | undefined;
  readonly description?: string | undefined;
  readonly end_time?: number | undefined;
  readonly error?: string | undefined;
  readonly is_backgrounded?: boolean | undefined;
};

export type Notified = {
  readonly task_id: string;
  readonly tool_use_id?: string | undefined;
  readonly status: "completed" | "failed" | "stopped";
  readonly output_file: string;
  readonly summary: string;
  readonly usage?: Usage | undefined;
  readonly ambient?: boolean | undefined;
};

export type Live = {
  readonly task_id: string;
  readonly task_type: string;
  readonly subagent_type?: string | undefined;
  readonly description: string;
  readonly parent_task_id?: string | undefined;
  readonly ambient?: boolean | undefined;
};

export const kindOf = (taskType: string): RunKind => {
  if (/agent|teammate/u.test(taskType)) {
    return "agent";
  }
  if (/bash|shell/u.test(taskType)) {
    return "shell";
  }
  if (taskType.includes("monitor")) {
    return "monitor";
  }
  return taskType.includes("workflow") ? "workflow" : "other";
};

const blank = (id: string, kind: RunKind, now: Date): Run => ({
  id,
  toolUseId: "",
  kind,
  description: "",
  agentType: "",
  command: "",
  background: false,
  status: "running",
  startedAt: now,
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

const change = (runs: Runs, found: (run: Run) => boolean, update: (run: Run) => Run): Runs =>
  runs.some(found) ? runs.map((run) => (found(run) ? update(run) : run)) : runs;

const byId =
  (id: string) =>
  (run: Run): boolean =>
    run.id === id;

const byToolUse =
  (toolUseId: string) =>
  (run: Run): boolean =>
    toolUseId !== "" && run.toolUseId === toolUseId;

/// One run per task, however its reports arrive. Claude Code names a
/// subagent by its Agent tool call, by its task id in background_tasks_changed
/// (which carries no tool call), and by both in task_started; whichever comes
/// first, the runs that match either id are folded into one before the update.
const merged = (a: Run, b: Run): Run => ({
  ...a,
  id: a.id === a.toolUseId && b.id !== b.toolUseId ? b.id : a.id,
  toolUseId: nonEmpty(b.toolUseId, a.toolUseId),
  kind: a.kind === "other" ? b.kind : a.kind,
  description: nonEmpty(b.description, a.description),
  agentType: nonEmpty(b.agentType, a.agentType),
  command: nonEmpty(b.command, a.command),
  background: a.background || b.background,
  startedAt: a.startedAt <= b.startedAt ? a.startedAt : b.startedAt,
  tokens: Math.max(a.tokens, b.tokens),
  toolUses: Math.max(a.toolUses, b.toolUses),
  lastTool: nonEmpty(b.lastTool, a.lastTool),
  lastSummary: nonEmpty(b.lastSummary, a.lastSummary),
  summary: nonEmpty(b.summary, a.summary),
  error: nonEmpty(b.error, a.error),
  parentId: nonEmpty(b.parentId, a.parentId),
  outputFile: nonEmpty(b.outputFile, a.outputFile),
});

const upsert = (runs: Runs, id: string, toolUseId: string, fresh: () => Run, update: (run: Run) => Run): Runs => {
  const found = (run: Run): boolean => run.id === id || byToolUse(toolUseId)(run);
  const matches = runs.filter(found);
  const [first, ...rest] = matches;
  if (first === undefined) {
    return [...runs, update(fresh())];
  }
  const one = update(rest.reduce(merged, first));
  const at = runs.indexOf(first);
  return [...runs.slice(0, at).filter((run) => !found(run)), one, ...runs.slice(at + 1).filter((run) => !found(run))];
};

const ended = (run: Run, status: RunStatus, now: Date): Run =>
  run.status === "running" ? { ...run, status, endedAt: run.endedAt ?? now } : run;

const nonEmpty = (next: string | undefined, current: string): string =>
  next === undefined || next === "" ? current : next;

export const started = (runs: Runs, task: Started, command: string, now: Date): Runs => {
  if (task.ambient === true) {
    return runs;
  }
  const toolUseId = task.tool_use_id ?? "";
  return upsert(
    runs,
    task.task_id,
    toolUseId,
    () => blank(task.task_id, kindOf(task.task_type ?? (task.subagent_type === undefined ? "" : "local_agent")), now),
    (run) => ({
      ...run,
      id: task.task_id,
      toolUseId: nonEmpty(toolUseId, run.toolUseId),
      kind: task.task_type === undefined ? run.kind : kindOf(task.task_type),
      description: nonEmpty(task.description, run.description),
      agentType: nonEmpty(task.subagent_type, run.agentType),
      command: nonEmpty(command, run.command),
      background: task.is_backgrounded ?? run.background,
      parentId: nonEmpty(task.parent_task_id, run.parentId),
      status: "running",
      endedAt: undefined,
    }),
  );
};

export const progressed = (runs: Runs, task: Progressed): Runs =>
  change(runs, byId(task.task_id), (run) => ({
    ...run,
    description: nonEmpty(task.description, run.description),
    agentType: nonEmpty(task.subagent_type, run.agentType),
    tokens: Math.max(run.tokens, task.usage.total_tokens),
    toolUses: Math.max(run.toolUses, task.usage.tool_uses),
    lastTool: nonEmpty(task.last_tool_name, run.lastTool),
    lastSummary: task.last_tool_name === undefined || task.last_tool_name === run.lastTool ? run.lastSummary : "",
    summary: nonEmpty(task.summary, run.summary),
  }));

const patchedStatus = (status: Patch["status"]): RunStatus | undefined => {
  switch (status) {
    case "pending":
    case "running":
    case "paused": {
      return "running";
    }
    case "completed": {
      return "completed";
    }
    case "failed": {
      return "failed";
    }
    case "killed": {
      return "stopped";
    }
    case undefined: {
      return undefined;
    }
  }
};

export const updated = (runs: Runs, id: string, patch: Patch, now: Date): Runs =>
  change(runs, byId(id), (run) => {
    const status = patchedStatus(patch.status) ?? run.status;
    const endedAt = patch.end_time === undefined ? undefined : new Date(patch.end_time);
    return {
      ...run,
      description: nonEmpty(patch.description, run.description),
      error: nonEmpty(patch.error, run.error),
      background: patch.is_backgrounded ?? run.background,
      status,
      endedAt: status === "running" ? undefined : (endedAt ?? run.endedAt ?? now),
    };
  });

export const notified = (runs: Runs, task: Notified, now: Date): Runs => {
  if (task.ambient === true) {
    return runs;
  }
  const found = (run: Run): boolean => run.id === task.task_id || byToolUse(task.tool_use_id ?? "")(run);
  return change(runs, found, (run) => ({
    ...ended(run, task.status, now),
    status: task.status,
    summary: nonEmpty(task.summary, run.summary),
    outputFile: nonEmpty(task.output_file, run.outputFile),
    tokens: Math.max(run.tokens, task.usage?.total_tokens ?? 0),
    toolUses: Math.max(run.toolUses, task.usage?.tool_uses ?? 0),
  }));
};

export const backgroundChanged = (runs: Runs, live: readonly Live[], now: Date): Runs => {
  const active = live.filter((task) => task.ambient !== true);
  const alive = new Set(active.map((task) => task.task_id));
  const kept = runs.map((run) => (run.background && !alive.has(run.id) ? ended(run, "completed", now) : run));
  return active.reduce<Runs>(
    (current, task) =>
      upsert(
        current,
        task.task_id,
        "",
        () => ({
          ...blank(task.task_id, kindOf(task.task_type), now),
          description: task.description,
          agentType: task.subagent_type ?? "",
          parentId: task.parent_task_id ?? "",
        }),
        (run) => ({ ...run, background: true }),
      ),
    kept,
  );
};

export type Called = { readonly description: string; readonly agentType: string; readonly background: boolean };

export const agentCalled = (runs: Runs, toolUseId: string, call: Called, now: Date): Runs =>
  runs.some(byToolUse(toolUseId)) ? runs : [...runs, { ...blank(toolUseId, "agent", now), toolUseId, ...call }];

export const subagentTool = (runs: Runs, parentToolUseId: string, name: string, summary: string): Runs =>
  change(runs, byToolUse(parentToolUseId), (run) => ({ ...run, lastTool: name, lastSummary: summary }));

export type Returned = {
  readonly toolUseId: string;
  readonly isError: boolean;
  readonly launched: { readonly taskId: string; readonly outputFile: string; readonly command: string } | undefined;
  readonly agent: { readonly tokens: number; readonly toolUses: number; readonly background: boolean } | undefined;
};

export const toolReturned = (runs: Runs, result: Returned, now: Date): Runs => {
  const { launched, agent } = result;
  if (launched !== undefined) {
    return upsert(
      runs,
      launched.taskId,
      result.toolUseId,
      () => blank(launched.taskId, "shell", now),
      (run) => ({
        ...run,
        id: launched.taskId,
        toolUseId: result.toolUseId,
        command: nonEmpty(launched.command, run.command),
        outputFile: nonEmpty(launched.outputFile, run.outputFile),
        background: true,
      }),
    );
  }
  if (agent === undefined) {
    return change(runs, byToolUse(result.toolUseId), (run) =>
      run.background ? run : ended(run, result.isError ? "failed" : "completed", now),
    );
  }
  return change(runs, byToolUse(result.toolUseId), (run) =>
    agent.background
      ? { ...run, background: true }
      : {
          ...ended(run, result.isError ? "failed" : "completed", now),
          tokens: Math.max(run.tokens, agent.tokens),
          toolUses: Math.max(run.toolUses, agent.toolUses),
        },
  );
};

export const settledAll = (runs: Runs, now: Date): Runs => runs.map((run) => ended(run, "stopped", now));

export const finishedDropped = (runs: Runs): Runs => runs.filter((run) => run.status === "running");

/// What the session shows as running inside it: every subagent, and the
/// shells, monitors and workflows that run in the background. A subagent's
/// foreground Bash call is also registered as a task (local_bash, not
/// backgrounded); it is that agent's current tool, already on its row, not a
/// run of its own, as in Claude Code's own task list.
export const shown = (runs: Runs): Runs => runs.filter((run) => run.kind === "agent" || run.background);

export const running = (runs: Runs, kind: RunKind): number =>
  shown(runs).filter((run) => run.kind === kind && run.status === "running").length;
