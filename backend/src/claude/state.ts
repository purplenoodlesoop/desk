import { create } from "@bufbuild/protobuf";
import { timestampFromDate } from "@bufbuild/protobuf/wkt";
import {
  ClaudeTabStateSchema,
  ContextUsageSchema,
  DraftSchema,
  BackgroundTaskSchema,
  ImageSchema,
  LivenessSchema,
  Phase,
  QueuedMessageSchema,
  RetrySchema,
  RunKind,
  RunSchema,
  RunStatus,
  TaskItemSchema,
  TaskStatus,
  TurnState,
  type ClaudeTabState,
  type Draft as DraftMessage,
  type Image as ImageMessage,
  type McpServer,
} from "../gen/desk/v1/claude_pb.js";
import type { Draft } from "../state/store.ts";
import type { Attachment, Queue } from "./queue.ts";
import type { Tasks, TaskStatus as Status } from "./tasks.ts";
import { shownTool, tokens, type Liveness, type Phase as LivePhase } from "./liveness.ts";
import { running, shown, type Run, type RunKind as Kind, type RunStatus as RunState, type Runs } from "./runs.ts";

export type Turn = "starting" | "idle" | "working" | "waiting" | "failed";

export type TabSnapshot = {
  readonly tabId: string;
  readonly sessionId: string | undefined;
  readonly turn: Turn;
  readonly model: string | undefined;
  readonly effort: string | undefined;
  readonly permissionMode: string | undefined;
  readonly context: { readonly used: number; readonly max: number } | undefined;
  readonly mcpServers: readonly McpServer[];
  readonly tasks: Tasks;
  readonly queue: Queue;
  readonly draft: Draft;
  readonly failure: string | undefined;
  readonly slashCommands: readonly string[];
  readonly suggestion: string;
  readonly liveness: Liveness | undefined;
  readonly background: readonly Background[];
  readonly runs: Runs;
  readonly weekShare?: number;
};

export type Background = { readonly id: string; readonly kind: string; readonly description: string };

const phaseOf = (phase: LivePhase): Phase => {
  switch (phase) {
    case "starting": {
      return Phase.STARTING;
    }
    case "thinking": {
      return Phase.THINKING;
    }
    case "responding": {
      return Phase.RESPONDING;
    }
    case "tool": {
      return Phase.TOOL;
    }
    case "compacting": {
      return Phase.COMPACTING;
    }
    case "requesting": {
      return Phase.REQUESTING;
    }
    case "retrying": {
      return Phase.RETRYING;
    }
  }
};

const runKind = (kind: Kind): RunKind => {
  switch (kind) {
    case "agent": {
      return RunKind.AGENT;
    }
    case "shell": {
      return RunKind.SHELL;
    }
    case "monitor": {
      return RunKind.MONITOR;
    }
    case "workflow": {
      return RunKind.WORKFLOW;
    }
    case "other": {
      return RunKind.OTHER;
    }
  }
};

const runStatus = (status: RunState): RunStatus => {
  switch (status) {
    case "running": {
      return RunStatus.RUNNING;
    }
    case "completed": {
      return RunStatus.COMPLETED;
    }
    case "failed": {
      return RunStatus.FAILED;
    }
    case "stopped": {
      return RunStatus.STOPPED;
    }
  }
};

const runOf = (run: Run): ReturnType<typeof create<typeof RunSchema>> =>
  create(RunSchema, {
    id: run.id,
    toolUseId: run.toolUseId,
    kind: runKind(run.kind),
    description: run.description,
    agentType: run.agentType,
    command: run.command,
    background: run.background,
    status: runStatus(run.status),
    startedAt: timestampFromDate(run.startedAt),
    ...(run.endedAt === undefined ? {} : { endedAt: timestampFromDate(run.endedAt) }),
    tokens: BigInt(run.tokens),
    toolUses: run.toolUses,
    lastTool: run.lastTool,
    lastSummary: run.lastSummary,
    summary: run.summary,
    error: run.error,
    parentId: run.parentId,
    hasOutput: run.outputFile !== "",
  });

const livenessOf = (live: Liveness, runs: Runs): ReturnType<typeof create<typeof LivenessSchema>> => {
  const tool = shownTool(live);
  return create(LivenessSchema, {
    turnStartedAt: timestampFromDate(live.turnStartedAt),
    phase: phaseOf(live.phase),
    phaseStartedAt: timestampFromDate(live.phaseStartedAt),
    tool: tool.name,
    toolSummary: tool.summary,
    outputTokens: BigInt(tokens(live)),
    thought: live.thought,
    runningSubagents: running(runs, "agent"),
    runningTools: live.tools.length,
    ...(tool.startedAt === undefined ? {} : { toolStartedAt: timestampFromDate(tool.startedAt) }),
    ...(live.retry === undefined
      ? {}
      : {
          retry: create(RetrySchema, {
            attempt: live.retry.attempt,
            maxAttempts: live.retry.maxAttempts,
            nextAt: timestampFromDate(live.retry.nextAt),
            error: live.retry.error,
            httpStatus: live.retry.httpStatus,
          }),
        }),
  });
};

const turnState = (turn: Turn): TurnState => {
  switch (turn) {
    case "starting": {
      return TurnState.STARTING;
    }
    case "idle": {
      return TurnState.IDLE;
    }
    case "working": {
      return TurnState.WORKING;
    }
    case "waiting": {
      return TurnState.WAITING_FOR_YOU;
    }
    case "failed": {
      return TurnState.FAILED;
    }
  }
};

const taskStatus = (status: Status): TaskStatus => {
  switch (status) {
    case "pending": {
      return TaskStatus.PENDING;
    }
    case "in_progress": {
      return TaskStatus.IN_PROGRESS;
    }
    case "completed": {
      return TaskStatus.COMPLETED;
    }
  }
};

const imageMessage = (attachment: Attachment): ImageMessage =>
  create(ImageSchema, { mediaType: attachment.mediaType, key: attachment.file });

export const draftMessage = (draft: Draft): DraftMessage =>
  create(DraftSchema, { text: draft.text, images: draft.images.map(imageMessage) });

export const claudeTabState = (snapshot: TabSnapshot): ClaudeTabState =>
  create(ClaudeTabStateSchema, {
    tabId: snapshot.tabId,
    sessionId: snapshot.sessionId ?? "",
    turn: turnState(snapshot.turn),
    model: snapshot.model ?? "",
    effort: snapshot.effort ?? "",
    permissionMode: snapshot.permissionMode ?? "",
    ...(snapshot.context === undefined
      ? {}
      : {
          context: create(ContextUsageSchema, {
            usedTokens: BigInt(Math.max(0, Math.round(snapshot.context.used))),
            maxTokens: BigInt(Math.max(0, Math.round(snapshot.context.max))),
          }),
        }),
    mcpServers: [...snapshot.mcpServers],
    tasks: snapshot.tasks.map((task) =>
      create(TaskItemSchema, { content: task.content, status: taskStatus(task.status), activeForm: task.activeForm ?? "" }),
    ),
    queue: snapshot.queue.map((message) =>
      create(QueuedMessageSchema, { id: message.id, text: message.text, images: message.images.map(imageMessage) }),
    ),
    draft: draftMessage(snapshot.draft),
    failure: snapshot.failure ?? "",
    slashCommands: [...snapshot.slashCommands],
    suggestion: snapshot.suggestion,
    background: snapshot.background.map((task) => create(BackgroundTaskSchema, task)),
    runs: shown(snapshot.runs).map(runOf),
    weekShare: snapshot.weekShare ?? 0,
    ...(snapshot.liveness === undefined ? {} : { liveness: livenessOf(snapshot.liveness, snapshot.runs) }),
  });
