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
  TaskItemSchema,
  TaskStatus,
  TurnState,
  type ClaudeTabState,
  type McpServer,
} from "../gen/desk/v1/claude_pb.js";
import type { Images } from "../host/images.ts";
import type { Draft } from "../state/store.ts";
import type { Attachment, Queue } from "./queue.ts";
import type { Tasks, TaskStatus as Status } from "./tasks.ts";
import { tokens, type Liveness, type Phase as LivePhase } from "./liveness.ts";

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
  readonly liveness: Liveness | undefined;
  readonly background: readonly Background[];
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
  }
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

export const claudeTabState = (snapshot: TabSnapshot, images: Images): ClaudeTabState => {
  const image = (attachment: Attachment): ReturnType<typeof create<typeof ImageSchema>> =>
    create(ImageSchema, { mediaType: attachment.mediaType, data: images.bytes(attachment) });
  return create(ClaudeTabStateSchema, {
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
      create(QueuedMessageSchema, { id: message.id, text: message.text, images: message.images.map(image) }),
    ),
    draft: create(DraftSchema, { text: snapshot.draft.text, images: snapshot.draft.images.map(image) }),
    failure: snapshot.failure ?? "",
    slashCommands: [...snapshot.slashCommands],
    background: snapshot.background.map((task) => create(BackgroundTaskSchema, task)),
    ...(snapshot.liveness === undefined
      ? {}
      : {
          liveness: create(LivenessSchema, {
            turnStartedAt: timestampFromDate(snapshot.liveness.turnStartedAt),
            phase: phaseOf(snapshot.liveness.phase),
            phaseStartedAt: timestampFromDate(snapshot.liveness.phaseStartedAt),
            tool: snapshot.liveness.tool,
            toolSummary: snapshot.liveness.toolSummary,
            outputTokens: BigInt(tokens(snapshot.liveness)),
            thought: snapshot.liveness.thought,
            runningSubagents: snapshot.liveness.subagents.size,
          }),
        }),
  });
};
