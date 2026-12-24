import type {
  AccountInfo,
  ModelInfo,
  SDKControlGetUsageResponse,
  SDKMessage,
  SDKRateLimitInfo,
  SDKUserMessage,
} from "@anthropic-ai/claude-agent-sdk";
import { randomUUID } from "node:crypto";
import { open } from "node:fs/promises";
import { isSignInError, judgeAccount, judgeInit } from "../gate/account.ts";
import type { Environment } from "../gate/environment.ts";
import type { Verdict } from "../gate/verdict.ts";
import type { ClaudeTabState, Item, McpServer } from "../gen/desk/v1/claude_pb.js";
import type { Images } from "../host/images.ts";
import { describe, type Log } from "../host/log.ts";
import type { ClaudeBinding } from "../layout/workspace.ts";
import { RefusedError } from "../refused.ts";
import type { Draft } from "../state/store.ts";
import type { Stop } from "../status/usage.ts";
import { apiMessageOf, blocksOf, field } from "./blocks.ts";
import { createChannel, type Channel } from "./channel.ts";
import { mcpServersOf } from "./mcp.ts";
import { asImageMediaType, userMessage, type OutgoingImage } from "./messages.ts";
import { asEffort, asPermissionMode, sessionOptions } from "./options.ts";
import * as queueOps from "./queue.ts";
import { createRequests, type Answer } from "./requests.ts";
import type { ClaudeQuery, Sdk } from "./sdk.ts";
import { claudeTabState, type Background, type Turn } from "./state.ts";
import { blockItemId, createTranscript } from "./transcript.ts";
import * as pulse from "./liveness.ts";
import { agentTools, agentUsageOf, launchedOf } from "./results.ts";
import * as runOps from "./runs.ts";
import { notificationNotice, voiceOf } from "./voice.ts";

export type SessionContext = {
  readonly sdk: Sdk;
  readonly env: Environment;
  readonly claude: () => Promise<string | undefined>;
  /** Whether Claude may run here; settles once the sign-in has been read. */
  readonly admitNew: () => Promise<Verdict>;
  readonly stopped: () => Stop;
  readonly onRateLimit: (info: SDKRateLimitInfo) => void;
  readonly onAccount: (account: AccountInfo) => void;
  /** The share of the weekly limit this tab has used this week, 0 to 1. */
  readonly weekShare: () => number;
  readonly images: Images;
  readonly log: Log;
  readonly now: () => Date;
  /** The model and effort a tab without its own choice runs on (deskd's setting). */
  readonly defaults?: { readonly model: string | undefined; readonly effort: string | undefined };
};

export type BindingPatch = Partial<Omit<ClaudeBinding, "kind">>;

export type SessionEvents = {
  readonly state: (state: ClaudeTabState) => void;
  readonly item: (item: Item) => void;
  readonly delta: (itemId: string, text: string) => void;
  readonly historyReset: () => void;
  readonly binding: (patch: BindingPatch) => void;
  readonly queue: (queue: queueOps.Queue) => void;
  readonly draft: (draft: Draft) => void;
  readonly waiting: (waiting: boolean) => void;
  readonly turnFinished: () => void;
  readonly name: (name: string) => void;
  /**
   * A turn ended with the session's cost so far at [total]; [resumed] when
   * this process took the conversation up from a saved session.
   */
  readonly spent?: (total: number, resumed: boolean) => void;
};

export type SessionInit = {
  readonly tabId: string;
  readonly cwd: string;
  readonly binding: ClaudeBinding;
  /** Instructions a program gave the tab, appended to Claude's system prompt. */
  readonly instructions?: string;
  readonly program?: boolean;
  readonly queue: queueOps.Queue;
  readonly draft: Draft;
};

export type Session = {
  readonly state: () => ClaudeTabState;
  readonly history: () => Promise<void>;
  readonly items: () => readonly Item[];
  readonly prompts: () => Promise<readonly string[]>;
  readonly send: (text: string, images: readonly OutgoingImage[], now: boolean) => Promise<string>;
  readonly editQueued: (id: string, text: string) => void;
  readonly reorderQueued: (ids: readonly string[]) => void;
  readonly dropQueued: (id: string) => void;
  readonly interrupt: () => Promise<void>;
  readonly answer: (requestId: string, answer: Answer) => void;
  readonly setPermissionMode: (mode: string) => Promise<void>;
  readonly setModel: (model: string) => Promise<void>;
  readonly setEffort: (effort: string) => Promise<void>;
  readonly models: () => Promise<readonly ModelInfo[]> | undefined;
  readonly reconnectMcp: (name: string) => Promise<void>;
  readonly toggleMcp: (name: string, enabled: boolean) => Promise<void>;
  readonly saveDraft: (draft: Draft) => void;
  /** Back to just before one of the owner's messages, as if it was never sent. */
  readonly rewind: (itemId: string) => Promise<void>;
  readonly ensureStarted: () => void;
  readonly usage: () => Promise<SDKControlGetUsageResponse | undefined>;
  readonly isOpen: () => boolean;
  readonly isWorking: () => boolean;
  /** Sends the tab's state again, after something it shows changed outside it. */
  readonly restate: () => void;
  readonly flushQueue: () => void;
  readonly readRunOutput: (runId: string) => Promise<RunOutput>;
  readonly stopRun: (runId: string) => Promise<void>;
  readonly close: () => void;
};

export type RunOutput = { readonly text: string; readonly truncated: boolean };

type Live = {
  readonly query: ClaudeQuery;
  readonly resumed: boolean;
  readonly input: Channel<SDKUserMessage>;
  readonly admittedInit: { value: boolean };
};

type Phase =
  | { readonly kind: "closed" }
  | { readonly kind: "starting"; readonly ready: Promise<Live | undefined> }
  | { readonly kind: "open"; readonly live: Live }
  | { readonly kind: "failed"; readonly reason: string };

type Uuid = `${string}-${string}-${string}-${string}-${string}`;

const uuidPattern = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/u;

const isUuid = (id: string): id is Uuid => uuidPattern.test(id);

const isToolResult = (block: unknown): boolean =>
  typeof block === "object" && block !== null && "type" in block && block.type === "tool_result";

const toolResultsOnly = (content: unknown): unknown => (Array.isArray(content) ? content.filter(isToolResult) : []);

const signInFailure = (error: string): string => `Claude Code could not sign in (${error}). Sign in again.`;

/* A tab that was never given a model, effort or mode runs on the owner's
   defaults for every tab: Opus 5.6, high effort, auto mode (deskd's setting
   can name others). */
const defaultMode = "auto";
const defaultModel = "claude-opus-5-6";
const defaultEffort = "high";

const aliases: ReadonlySet<string> = new Set(["fable", "opus", "sonnet", "haiku", "mythos"]);

/**
 * Whether the model Claude Code says it runs is the one the tab chose: the
 * same id (a `[1m]`-style suffix aside), or an alias's family (`fable` runs
 * as `claude-fable-5-2`).
 */
const bare = (id: string): string => id.replace(/\[[^\]]*\]$/u, "");

export const modelMatches = (chosen: string, running: string): boolean => {
  if (chosen === "default") {
    return true;
  }
  return aliases.has(chosen) ? bare(running).startsWith(`claude-${chosen}-`) : bare(running) === bare(chosen);
};

const mcpSettleMs = 15_000;

const liveStateMs = 150;

const outputTail = 64 * 1024;

const readTail = async (path: string): Promise<RunOutput> => {
  const file = await open(path, "r");
  try {
    const { size } = await file.stat();
    const length = Math.min(size, outputTail);
    const buffer = Buffer.alloc(length);
    await file.read(buffer, 0, length, size - length);
    return { text: buffer.toString("utf8"), truncated: size > length };
  } finally {
    await file.close();
  }
};

export const createSession = (context: SessionContext, init: SessionInit, events: SessionEvents): Session => {
  const keepImage = (mediaType: string, data: Uint8Array): string => context.images.put(mediaType, data).file;
  const transcript = createTranscript(keepImage);
  const streams = new Map<string, string>();
  const self: {
    phase: Phase;
    working: boolean;
    held: boolean;
    sessionId: string | undefined;
    /** The model the tab chose (its stored binding), which every open starts with. */
    model: string | undefined;
    /** The model Claude Code last said it runs, which the header shows. */
    running: string | undefined;
    effort: string | undefined;
    appliedEffort: string | undefined;
    liveness: pulse.Liveness | undefined;
    background: readonly Background[];
    runs: runOps.Runs;
    stateTimer: NodeJS.Timeout | undefined;
    permissionMode: string | undefined;
    contextUsage: { readonly used: number; readonly max: number } | undefined;
    mcp: readonly McpServer[];
    slash: readonly string[];
    suggestion: string;
    queue: queueOps.Queue;
    draft: Draft;
    history: Promise<void> | undefined;
    interruptedAtLoad: boolean;
  } = {
    phase: { kind: "closed" },
    working: false,
    held: false,
    sessionId: init.binding.sessionId,
    model: init.binding.model ?? context.defaults?.model ?? defaultModel,
    running: undefined,
    effort: init.binding.effort ?? context.defaults?.effort ?? defaultEffort,
    appliedEffort: undefined,
    liveness: undefined,
    background: [],
    runs: [],
    stateTimer: undefined,
    permissionMode: init.binding.permissionMode ?? defaultMode,
    contextUsage: undefined,
    mcp: [],
    slash: [],
    suggestion: "",
    queue: init.queue,
    draft: init.draft,
    history: undefined,
    interruptedAtLoad: init.binding.running,
  };

  const turn = (): Turn => {
    switch (self.phase.kind) {
      case "failed": {
        return "failed";
      }
      case "starting": {
        return "starting";
      }
      case "closed":
      case "open": {
        if (requests.waiting()) {
          return "waiting";
        }
        return self.working ? "working" : "idle";
      }
    }
  };

  const state = (): ClaudeTabState =>
    claudeTabState({
      tabId: init.tabId,
      sessionId: self.sessionId,
      turn: turn(),
      model: self.running ?? self.model,
      effort: self.effort ?? self.appliedEffort,
      permissionMode: self.permissionMode,
      context: self.contextUsage,
      mcpServers: self.mcp,
      tasks: transcript.tasks(),
      queue: self.queue,
      draft: self.draft,
      failure: self.phase.kind === "failed" ? self.phase.reason : undefined,
      slashCommands: self.slash,
      suggestion: self.suggestion,
      liveness: self.liveness,
      background: self.background,
      runs: self.runs,
      weekShare: context.weekShare(),
    });

  const emitState = (): void => {
    if (self.stateTimer !== undefined) {
      clearTimeout(self.stateTimer);
      self.stateTimer = undefined;
    }
    events.state(state());
  };

  const emitStateSoon = (): void => {
    self.stateTimer ??= setTimeout(emitState, liveStateMs);
  };

  const living = (update: (current: pulse.Liveness) => pulse.Liveness): void => {
    if (self.liveness !== undefined) {
      self.liveness = update(self.liveness);
      emitStateSoon();
    }
  };

  const changeRuns = (update: (current: runOps.Runs) => runOps.Runs): void => {
    const next = update(self.runs);
    if (next !== self.runs) {
      self.runs = next;
      emitStateSoon();
    }
  };

  const commandOf = (toolUseId: string | undefined): string =>
    toolUseId === undefined ? "" : (field(transcript.input(toolUseId), "command") ?? "");

  const requests = createRequests({
    transcript,
    item: events.item,
    changed: (waiting) => {
      events.waiting(waiting);
      emitState();
    },
    unattended: () => init.program === true && self.permissionMode === "bypassPermissions",
    now: context.now,
  });

  const emitItems = (items: readonly Item[]): void => {
    for (const item of items) {
      events.item(item);
    }
  };

  const setWorking = (working: boolean): void => {
    if (self.working !== working) {
      self.working = working;
      self.liveness = working ? pulse.begin(context.now()) : undefined;
      events.binding({ running: working });
    }
  };

  const line = (kind: "notice" | "interrupted", text: string): void => {
    events.item(transcript.put(randomUUID(), "", { case: kind, value: text }, context.now()));
  };

  const processGone = (why: string): void => {
    if (self.working) {
      line("interrupted", why);
    }
    setWorking(false);
    self.runs = runOps.settledAll(self.runs, context.now());
    requests.settleAll();
  };

  const refuse = (reason: string): void => {
    // A turn that cannot run is not running: nothing to carry on after a restart.
    events.binding({ running: false });
    self.phase = { kind: "failed", reason };
    context.log(`claude tab ${init.tabId} refused: ${reason}`);
    emitState();
  };

  const fail = (reason: string): void => {
    // A turn that cannot run is not running: nothing to carry on after a restart.
    events.binding({ running: false });
    const live = self.phase.kind === "open" ? self.phase.live : undefined;
    self.phase = { kind: "failed", reason };
    processGone("The session stopped during this turn.");
    context.log(`claude tab ${init.tabId} failed: ${reason}`);
    if (live !== undefined) {
      live.input.end();
      live.query.close();
    }
    emitState();
  };

  const failureReason = (): string => (self.phase.kind === "failed" ? self.phase.reason : "The session did not start");

  const background = (what: string, task: Promise<void>): void => {
    task.catch((error: unknown) => {
      context.log(`claude tab ${init.tabId}: ${what} unavailable: ${describe(error)}`);
    });
  };

  const loadHistory = (): Promise<void> => {
    self.history ??= (async (): Promise<void> => {
      const sessionId = self.sessionId;
      if (sessionId !== undefined) {
        try {
          transcript.loadHistory(await context.sdk.getSessionMessages(sessionId, { dir: init.cwd }), context.now());
        } catch (error) {
          context.log(`claude tab ${init.tabId}: transcript of ${sessionId} unreadable: ${describe(error)}`);
        }
      }
      if (self.interruptedAtLoad) {
        self.interruptedAtLoad = false;
        line("interrupted", "deskd stopped during this turn.");
        events.binding({ running: false });
      }
    })();
    return self.history;
  };

  const refreshName = async (): Promise<void> => {
    const sessionId = self.sessionId;
    if (sessionId === undefined) {
      return;
    }
    const info = await context.sdk.getSessionInfo(sessionId, { dir: init.cwd });
    const name = info?.customTitle ?? info?.summary;
    if (name !== undefined && name !== "") {
      events.name(name);
    }
  };

  /* Claude Code can run another model than the tab's choice: a refusal that
     fell back to another model, a session taken up again after an error.
     The tab's choice is put back, and the log says so. */
  const holdChoice = async (live: Live): Promise<void> => {
    const chosen = self.model;
    const running = self.running;
    if (chosen === undefined || running === undefined || modelMatches(chosen, running)) {
      return;
    }
    context.log(`claude tab ${init.tabId}: running ${running}, not its chosen ${chosen}; putting ${chosen} back`);
    await live.query.setModel(chosen);
    self.running = chosen;
    emitState();
  };

  const refreshContext = async (live: Live): Promise<void> => {
    const usage = await live.query.getContextUsage({ detail: "summary" });
    self.contextUsage = { used: usage.totalTokens, max: usage.maxTokens };
    // A tab that has not run a turn yet knows its model only from this.
    self.running ??= usage.model;
    emitState();
  };

  const refreshMcp = async (live: Live): Promise<void> => {
    self.mcp = mcpServersOf(await live.query.mcpServerStatus());
    emitState();
  };

  const bindSession = (sessionId: string): void => {
    if (sessionId !== "" && sessionId !== self.sessionId) {
      self.sessionId = sessionId;
      events.binding({ sessionId });
      emitState();
    }
  };

  const push = (target: Live, id: string, text: string, images: readonly OutgoingImage[], priority: "now" | "next"): void => {
    const uuid = isUuid(id) ? id : randomUUID();
    target.input.push(userMessage(uuid, text, images, priority));
    const keys = images.map((image) => keepImage(image.mediaType, image.data));
    events.item(transcript.put(uuid, "", { case: "userText", value: text }, context.now(), keys));
    if (priority === "next") {
      self.runs = runOps.finishedDropped(self.runs);
      setWorking(true);
    }
    emitState();
  };

  const outgoingOf = (attachments: readonly queueOps.Attachment[]): readonly OutgoingImage[] =>
    attachments.flatMap((attachment) => {
      const mediaType = asImageMediaType(attachment.mediaType);
      return mediaType === undefined ? [] : [{ mediaType, data: context.images.bytes(attachment) }];
    });

  const sendHead = (live: Live): void => {
    if (self.held || self.working || context.stopped().kind !== "none") {
      return;
    }
    const [head, rest] = queueOps.takeHead(self.queue);
    if (head === undefined) {
      return;
    }
    self.queue = rest;
    events.queue(self.queue);
    push(live, head.id, head.text, outgoingOf(head.images), "next");
  };

  const turnEnded = (live: Live): void => {
    setWorking(false);
    events.turnFinished();
    emitState();
    background("context usage", refreshContext(live));
    background("MCP status", refreshMcp(live));
    background("session name", refreshName());
    sendHead(live);
  };

  const handleSystem = (live: Live, message: Extract<SDKMessage, { type: "system" }>): void => {
    switch (message.subtype) {
      case "init": {
        const verdict = judgeInit(message.apiKeySource);
        if (verdict.kind === "refused") {
          fail(verdict.reason);
          return;
        }
        if (!live.admittedInit.value) {
          live.admittedInit.value = true;
          context.log(`claude tab ${init.tabId}: session ${message.session_id} admitted, apiKeySource ${message.apiKeySource}`);
        }
        self.running = message.model;
        background("the tab's model", holdChoice(live));
        self.permissionMode = message.permissionMode;
        self.appliedEffort = message.effort ?? self.appliedEffort;
        self.slash = message.slash_commands;
        self.mcp = self.mcp.length === 0 ? mcpServersOf(message.mcp_servers) : self.mcp;
        emitState();
        break;
      }
      case "compact_boundary": {
        const { trigger, pre_tokens: before } = message.compact_metadata;
        events.item(transcript.put(message.uuid, "", { case: "compaction", value: `Compacted (${trigger}, ${before} tokens before)` }, context.now()));
        break;
      }
      case "api_retry": {
        if (isSignInError(message.error)) {
          fail(signInFailure(message.error));
          break;
        }
        const now = context.now();
        living((current) =>
          pulse.retrying(
            current,
            {
              attempt: message.attempt,
              maxAttempts: message.max_retries,
              nextAt: new Date(now.getTime() + message.retry_delay_ms),
              error: message.error,
              httpStatus: message.error_status ?? 0,
            },
            now,
          ),
        );
        break;
      }
      case "status": {
        const now = context.now();
        if (message.status === "compacting") {
          living((current) => pulse.compacting(current, now));
        } else if (message.status === "requesting") {
          living((current) => pulse.requesting(current, now));
        } else {
          living((current) => pulse.compacted(current, now));
        }
        if (message.permissionMode !== undefined) {
          self.permissionMode = message.permissionMode;
          emitState();
        }
        break;
      }
      case "commands_changed": {
        self.slash = message.commands.map((command) => command.name);
        emitState();
        break;
      }
      case "local_command_output": {
        line("notice", message.content);
        break;
      }
      case "informational": {
        if (message.level !== "info") {
          line("notice", message.content);
        }
        break;
      }
      case "background_tasks_changed": {
        self.background = message.tasks
          .filter((task) => task.ambient !== true)
          .map((task) => ({ id: task.task_id, kind: task.task_type, description: task.description }));
        self.runs = runOps.backgroundChanged(self.runs, message.tasks, context.now());
        emitState();
        break;
      }
      case "task_started": {
        changeRuns((current) => runOps.started(current, message, commandOf(message.tool_use_id), context.now()));
        break;
      }
      case "task_progress": {
        changeRuns((current) => runOps.progressed(current, message));
        break;
      }
      case "task_updated": {
        changeRuns((current) => runOps.updated(current, message.task_id, message.patch, context.now()));
        break;
      }
      case "task_notification": {
        const notice = notificationNotice(message, transcript.describe);
        if (notice !== undefined) {
          events.item(transcript.notice(message.uuid, "", notice, context.now()));
        }
        changeRuns((current) => runOps.notified(current, message, context.now()));
        break;
      }
      case "thinking_tokens": {
        living((current) => pulse.thinkingTokens(current, message.estimated_tokens));
        break;
      }
      case "control_request_progress":
      case "elicitation_complete":
      case "files_persisted":
      case "hook_progress":
      case "hook_response":
      case "hook_started":
      case "memory_recall":
      case "mirror_error":
      case "model_refusal_fallback":
      case "model_refusal_no_fallback":
      case "notification":
      case "permission_denied":
      case "plugin_install":
      case "session_state_changed":
      case "session_writes_lost":
      case "worker_shutting_down": {
        break;
      }
    }
  };

  const followStream = (event: Extract<SDKMessage, { type: "stream_event" }>["event"]): void => {
    const now = context.now();
    switch (event.type) {
      case "message_start": {
        setWorking(true);
        living((current) => pulse.messageStarted(current, now));
        break;
      }
      case "content_block_start": {
        const block = event.content_block;
        const kind: pulse.Block =
          block.type === "thinking" || block.type === "text" || block.type === "tool_use" ? block.type : "other";
        living((current) => pulse.blockStarted(current, kind, block.type === "tool_use" ? block.name : "", now));
        break;
      }
      case "content_block_delta": {
        const { delta } = event;
        if (delta.type === "thinking_delta") {
          living((current) => pulse.thinkingDelta(current, delta.thinking));
        } else if (delta.type === "text_delta") {
          living((current) => pulse.streamed(current, delta.text.length));
        } else if (delta.type === "input_json_delta") {
          living((current) => pulse.streamed(current, delta.partial_json.length));
        }
        break;
      }
      case "message_delta": {
        living((current) => pulse.outputTokens(current, event.usage.output_tokens));
        break;
      }
      case "content_block_stop":
      case "message_stop": {
        break;
      }
    }
  };

  const handleStream = (message: Extract<SDKMessage, { type: "stream_event" }>): void => {
    const { event } = message;
    const parent = message.parent_tool_use_id ?? "";
    if (parent === "") {
      followStream(event);
    }
    if (event.type === "message_start") {
      streams.set(parent, event.message.id);
      return;
    }
    const messageId = streams.get(parent);
    if (messageId === undefined) {
      return;
    }
    if (event.type === "content_block_start" && event.content_block.type === "text") {
      events.item(transcript.streamStart(messageId, event.index, parent, context.now()));
    } else if (event.type === "content_block_delta" && event.delta.type === "text_delta") {
      events.delta(blockItemId(messageId, event.index), event.delta.text);
    }
  };

  const handle = (live: Live, message: SDKMessage): void => {
    const now = context.now();
    if (message.type !== "conversation_reset") {
      bindSession(message.session_id ?? "");
    }
    switch (message.type) {
      case "system": {
        handleSystem(live, message);
        break;
      }
      case "assistant": {
        if (message.error !== undefined && isSignInError(message.error)) {
          fail(signInFailure(message.error));
          return;
        }
        const api = apiMessageOf(message.message);
        if (api?.model !== undefined && (message.parent_tool_use_id ?? "") === "" && api.model !== self.running) {
          self.running = api.model;
          emitStateSoon();
        }
        if (api !== undefined) {
          const items = transcript.assistant(api, message.parent_tool_use_id ?? "", now);
          emitItems(items);
          const parent = message.parent_tool_use_id ?? "";
          const calls = items.flatMap((item) =>
            item.content.case === "toolCall"
              ? [{ id: item.content.value.toolUseId, name: item.content.value.name, summary: item.content.value.summary }]
              : [],
          );
          if (parent === "") {
            living((current) => pulse.toolsCalled(current, calls, now));
          }
          self.runs = calls.reduce((current, call) => {
            const input = transcript.input(call.id);
            const opened = agentTools.has(call.name)
              ? runOps.agentCalled(
                  current,
                  call.id,
                  {
                    description: field(input, "description") ?? call.summary,
                    agentType: field(input, "subagent_type") ?? "",
                    background: typeof input === "object" && input !== null && "run_in_background" in input && input.run_in_background === true,
                  },
                  now,
                )
              : current;
            return parent === "" ? opened : runOps.subagentTool(opened, parent, call.name, call.summary);
          }, self.runs);
          emitState();
        }
        break;
      }
      case "user": {
        const api = apiMessageOf(message.message);
        if (api !== undefined) {
          const parent = message.parent_tool_use_id ?? "";
          const echoed = parent === "" && voiceOf(message, "").kind !== "notice";
          const content = echoed ? toolResultsOnly(api.content) : api.content;
          if (parent === "") {
            const results = blocksOf(content).flatMap((block) => (block.type === "tool_result" ? [block] : []));
            const structured = results.length === 1 ? message.tool_use_result : undefined;
            living((current) => pulse.toolsReturned(current, results.map((block) => block.tool_use_id), now));
            self.runs = results.reduce((current, block) => {
              const launched = launchedOf(structured);
              const name = transcript.get(block.tool_use_id);
              const isAgent = name?.content.case === "toolCall" && agentTools.has(name.content.value.name);
              return runOps.toolReturned(
                current,
                {
                  toolUseId: block.tool_use_id,
                  isError: block.is_error === true,
                  launched: launched === undefined ? undefined : { ...launched, command: commandOf(block.tool_use_id) },
                  agent: isAgent ? agentUsageOf(structured, "") : undefined,
                },
                now,
              );
            }, self.runs);
          }
          emitItems(transcript.user(message.uuid ?? randomUUID(), { ...api, content }, parent, message.tool_use_result, now, message));
          emitState();
        }
        break;
      }
      case "stream_event": {
        handleStream(message);
        break;
      }
      case "result": {
        if (message.subtype !== "success") {
          const why = message.errors.filter((error) => error !== "").join("; ");
          line("notice", `The turn ended with ${message.subtype.replaceAll("_", " ")}${why === "" ? "." : `: ${why}`}`);
          context.log(`claude tab ${init.tabId}: turn ended with ${message.subtype}${why === "" ? "" : `: ${why}`}`);
        } else if (message.is_error) {
          line("notice", message.result);
        }
        if (Number.isFinite(message.total_cost_usd)) {
          events.spent?.(message.total_cost_usd, live.resumed);
        }
        if (message.duration_ms > 0) {
          events.item(transcript.worked(`worked:${randomUUID()}`, message.duration_ms, now));
        }
        if ((message.subtype === "success" ? (message.queued_turn_count ?? 0) : 0) === 0) {
          turnEnded(live);
        }
        background("the tab's model", holdChoice(live));
        break;
      }
      case "prompt_suggestion": {
        self.suggestion = message.suggestion;
        emitState();
        break;
      }
      case "rate_limit_event": {
        context.onRateLimit(message.rate_limit_info);
        break;
      }
      case "auth_status": {
        if (message.error !== undefined) {
          fail(signInFailure(message.error));
        }
        break;
      }
      case "conversation_reset": {
        transcript.reset();
        self.sessionId = message.new_conversation_id;
        events.binding({ sessionId: message.new_conversation_id });
        events.historyReset();
        emitState();
        break;
      }
      case "tool_progress":
      case "tool_use_summary": {
        break;
      }
    }
  };

  const consume = async (live: Live): Promise<void> => {
    try {
      for await (const message of live.query) {
        if (self.phase.kind !== "open" || self.phase.live !== live) {
          break;
        }
        handle(live, message);
      }
    } catch (error) {
      context.log(`claude tab ${init.tabId}: session ended: ${describe(error)}`);
    }
    if (self.phase.kind === "open" && self.phase.live === live) {
      self.phase = { kind: "closed" };
      processGone("The session stopped during this turn.");
      emitState();
    }
  };

  const start = async (): Promise<Live | undefined> => {
    await loadHistory();
    const admission = await context.admitNew();
    if (admission.kind === "refused") {
      refuse(admission.reason);
      return undefined;
    }
    const claude = await context.claude();
    if (claude === undefined) {
      refuse("Claude Code (claude) was not found on the login shell's PATH");
      return undefined;
    }
    const resumed = self.sessionId !== undefined;
    const input = createChannel<SDKUserMessage>();
    const query = context.sdk.query({
      prompt: input.values,
      options: sessionOptions({
        claude,
        cwd: init.cwd,
        env: context.env,
        resume: self.sessionId,
        permissionMode: asPermissionMode(self.permissionMode),
        model: self.model,
        effort: asEffort(self.effort),
        ...(init.instructions === undefined ? {} : { instructions: init.instructions }),
        canUseTool: requests.canUseTool,
        stderr: (data) => {
          context.log(`claude tab ${init.tabId} stderr: ${data.trim().slice(0, 500)}`);
        },
        onEffort: (level) => {
          if (self.appliedEffort !== level) {
            self.appliedEffort = level;
            emitState();
          }
        },
      }),
    });
    const account = await query.accountInfo().catch((error: unknown) => {
      context.log(`claude tab ${init.tabId}: account info failed: ${describe(error)}`);
      return undefined;
    });
    const verdict = judgeAccount(account);
    if (verdict.kind === "refused" || account === undefined) {
      input.end();
      query.close();
      refuse(verdict.kind === "refused" ? verdict.reason : "Claude Code did not report the account");
      return undefined;
    }
    context.onAccount(account);
    const live: Live = { query, resumed, input, admittedInit: { value: false } };
    self.phase = { kind: "open", live };
    emitState();
    background("session", consume(live));
    background("MCP status", refreshMcp(live));
    background("context usage", refreshContext(live));
    setTimeout(() => {
      background("MCP status", refreshMcp(live));
    }, mcpSettleMs).unref();
    return live;
  };

  const live = async (): Promise<Live> => {
    const ready = ((): Promise<Live | undefined> => {
      switch (self.phase.kind) {
        case "open": {
          return Promise.resolve(self.phase.live);
        }
        case "starting": {
          return self.phase.ready;
        }
        case "closed":
        case "failed": {
          const starting = start();
          self.phase = { kind: "starting", ready: starting };
          emitState();
          return starting;
        }
      }
    })();
    const started = await ready;
    if (started === undefined) {
      throw new RefusedError("failedPrecondition", failureReason());
    }
    return started;
  };

  const refuseWhenStopped = (): void => {
    const stop = context.stopped();
    switch (stop.kind) {
      case "none": {
        break;
      }
      case "until": {
        throw new RefusedError("failedPrecondition", `Limit reached, resets ${stop.until.toISOString()}`);
      }
      case "unknownEnd": {
        throw new RefusedError("failedPrecondition", "Limit reached, the reset time is not known yet");
      }
    }
  };

  const send = async (text: string, images: readonly OutgoingImage[], now: boolean): Promise<string> => {
    refuseWhenStopped();
    if (self.suggestion !== "") {
      self.suggestion = "";
      emitState();
    }
    const target = await live();
    if (self.working && now) {
      push(target, randomUUID(), text, images, "now");
      return "";
    }
    if (self.working || (self.held && self.queue.length > 0)) {
      const id = randomUUID();
      const attachments = images.map((image) => context.images.put(image.mediaType, image.data));
      self.queue = queueOps.enqueue(self.queue, { id, text, images: attachments });
      events.queue(self.queue);
      self.held = false;
      sendHead(target);
      emitState();
      return queueOps.has(self.queue, id) ? id : "";
    }
    self.held = false;
    push(target, randomUUID(), text, images, "next");
    return "";
  };

  const changeQueue = (next: queueOps.Queue): void => {
    self.queue = next;
    events.queue(next);
    emitState();
  };

  const requireQueued = (id: string): void => {
    if (!queueOps.has(self.queue, id)) {
      throw new RefusedError("notFound", "That message is no longer queued");
    }
  };

  const openLive = (): Live | undefined => (self.phase.kind === "open" ? self.phase.live : undefined);

  const refuseWhileWorking = (): void => {
    if (self.working || self.phase.kind === "starting") {
      throw new RefusedError("failedPrecondition", "Claude is working: stop it first, then go back");
    }
  };

  /* Claude Code keeps a conversation as a file of its own, so going back is a
     copy of it cut before the message: the tab goes on in the copy, and the
     original is left whole, a way back to it. */
  const rewind = async (itemId: string): Promise<void> => {
    refuseWhileWorking();
    const before = self.sessionId;
    const said = before === undefined ? [] : await context.sdk.getSessionMessages(before, { dir: init.cwd });
    const at = said.findIndex((message) => message.uuid === itemId && message.type === "user");
    if (before === undefined || at === -1) {
      throw new RefusedError("failedPrecondition", "That message is from before the conversation was compacted, so there is no going back to it");
    }
    const last = said[at - 1];
    const info = await context.sdk.getSessionInfo(before, { dir: init.cwd });
    const title = info?.customTitle ?? info?.summary;
    const copy =
      last === undefined
        ? undefined
        : (await context.sdk.forkSession(before, { dir: init.cwd, upToMessageId: last.uuid, ...(title === undefined ? {} : { title }) })).sessionId;
    refuseWhileWorking();
    const target = openLive();
    self.phase = { kind: "closed" };
    processGone("The conversation went back.");
    target?.input.end();
    target?.query.close();
    context.log(`claude tab ${init.tabId}: back from ${before} to ${copy ?? "its start"}`);
    self.sessionId = copy;
    self.runs = [];
    self.suggestion = "";
    self.contextUsage = undefined;
    streams.clear();
    transcript.reset();
    self.history = undefined;
    events.binding({ sessionId: copy, running: false });
    await loadHistory();
    events.historyReset();
    emitState();
  };

  return {
    rewind,
    state,
    history: loadHistory,
    items: () => transcript.items(),
    prompts: async () => {
      await loadHistory();
      return transcript.prompts();
    },
    send,
    editQueued: (id, text) => {
      requireQueued(id);
      changeQueue(queueOps.edit(self.queue, id, text));
    },
    reorderQueued: (ids) => {
      const next = queueOps.reorder(self.queue, ids);
      if (next === undefined) {
        throw new RefusedError("invalid", "The order must name every queued message exactly once");
      }
      changeQueue(next);
    },
    dropQueued: (id) => {
      requireQueued(id);
      changeQueue(queueOps.drop(self.queue, id));
    },
    interrupt: async () => {
      const target = openLive();
      if (target === undefined || !self.working) {
        return;
      }
      self.held = true;
      await target.query.interrupt();
      line("interrupted", "Interrupted by the owner.");
    },
    answer: requests.answer,
    setPermissionMode: async (mode) => {
      const parsed = asPermissionMode(mode);
      if (parsed === undefined) {
        throw new RefusedError("invalid", `Unknown permission mode ${mode}`);
      }
      const target = openLive();
      const applied = target === undefined ? parsed : ((await target.query.setPermissionMode(parsed))?.mode ?? parsed);
      self.permissionMode = applied;
      events.binding({ permissionMode: applied });
      emitState();
    },
    setModel: async (model) => {
      const chosen = model === "" ? undefined : model;
      const target = openLive();
      if (target !== undefined) {
        await target.query.setModel(chosen);
      }
      self.model = chosen;
      self.running = chosen;
      events.binding({ model: chosen });
      emitState();
    },
    setEffort: async (effort) => {
      const parsed = asEffort(effort);
      if (parsed === undefined && effort !== "") {
        throw new RefusedError("invalid", `Unknown effort ${effort}`);
      }
      const target = openLive();
      if (target !== undefined) {
        await target.query.applyFlagSettings({ effortLevel: parsed ?? null });
      }
      self.effort = parsed;
      events.binding({ effort: parsed });
      emitState();
    },
    models: () => openLive()?.query.supportedModels(),
    reconnectMcp: async (name) => {
      const target = await live();
      await target.query.reconnectMcpServer(name);
      await refreshMcp(target);
    },
    toggleMcp: async (name, enabled) => {
      const target = await live();
      await target.query.toggleMcpServer(name, enabled);
      await refreshMcp(target);
    },
    saveDraft: (draft) => {
      self.draft = draft;
      events.draft(draft);
      emitState();
    },
    ensureStarted: () => {
      if (self.phase.kind === "closed") {
        live().catch((error: unknown) => {
          context.log(`claude tab ${init.tabId}: not started: ${describe(error)}`);
        });
      }
    },
    usage: () => {
      const target = openLive();
      if (target === undefined) {
        return Promise.resolve(undefined);
      }
      return target.query.usage_EXPERIMENTAL_MAY_CHANGE_DO_NOT_RELY_ON_THIS_API_YET({ skipBehaviors: true }).catch((error: unknown) => {
        context.log(`claude tab ${init.tabId}: usage unavailable: ${describe(error)}`);
        return undefined;
      });
    },
    isOpen: () => self.phase.kind === "open",
    isWorking: () => self.working,
    restate: emitState,
    flushQueue: () => {
      const target = openLive();
      if (target !== undefined) {
        sendHead(target);
      }
    },
    readRunOutput: (runId) => {
      const run = self.runs.find((each) => each.id === runId);
      return run === undefined || run.outputFile === ""
        ? Promise.reject(new RefusedError("notFound", "That run has no output to show"))
        : readTail(run.outputFile);
    },
    stopRun: async (runId) => {
      const target = openLive();
      const run = self.runs.find((each) => each.id === runId);
      if (target === undefined || run?.status !== "running") {
        throw new RefusedError("failedPrecondition", "That run is not running");
      }
      await target.query.stopTask(runId);
    },
    close: () => {
      const target = openLive();
      self.phase = { kind: "closed" };
      processGone("The tab was closed during this turn.");
      if (target !== undefined) {
        target.input.end();
        target.query.close();
      }
    },
  };
};
