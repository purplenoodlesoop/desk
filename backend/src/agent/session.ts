import { homedir } from "node:os";
import { join } from "node:path";
import { setTimeout as delay } from "node:timers/promises";
import { create } from "@bufbuild/protobuf";
import type { ModelInfo } from "@anthropic-ai/claude-agent-sdk";
import {
  PROTOCOL_VERSION,
  RequestError,
  type ContentBlock,
  type InitializeResponse,
  type SessionConfigOption,
  type StopReason,
} from "@agentclientprotocol/sdk";
import { randomUUID } from "node:crypto";
import type { OutgoingImage } from "../claude/messages.ts";
import { asEffort } from "../claude/options.ts";
import * as queueOps from "../claude/queue.ts";
import type { Answer } from "../claude/requests.ts";
import type { RunOutput, Session, SessionEvents } from "../claude/session.ts";
import { claudeTabState } from "../claude/state.ts";
import type { Runs } from "../claude/runs.ts";
import type { Tasks } from "../claude/tasks.ts";
import { createTranscript } from "../claude/transcript.ts";
import * as pulse from "../claude/liveness.ts";
import type { Environment } from "../gate/environment.ts";
import { ClaudeTabStateSchema, type ClaudeTabState, type Item } from "../gen/desk/v1/claude_pb.js";
import type { Images } from "../host/images.ts";
import { describe, type Log } from "../host/log.ts";
import type { AgentBinding } from "../layout/workspace.ts";
import { RefusedError } from "../refused.ts";
import type { Draft } from "../state/store.ts";
import { commandsUnder, treeOf, type Proc } from "./commands.ts";
import { connectAgent, type AgentLink } from "./connection.ts";
import type { Judge } from "./judge.ts";
import { createPermissions } from "./permissions.ts";
import { anthropicRefusal, isAnthropic, legacyModelsOf, nothingReported, reasoningOf, reportedOf, type Reasoning, type Reported } from "./provider.ts";
import { argsFor, byFlags, trusting, type KnownAgent } from "./registry.ts";
import { createUpdates } from "./updates.ts";

export type AgentSessionContext = {
  /** Settles once the configured agents have been read. */
  readonly known: () => Promise<unknown>;
  readonly agent: () => KnownAgent | undefined;
  readonly env: Environment;
  readonly images: Images;
  readonly log: Log;
  readonly now: () => Date;
  /** The machine's processes, to find the commands the agent left running. */
  readonly processes: () => Promise<readonly Proc[]>;
  readonly kill: (pid: number) => void;
  /** What reads the agent's actions on auto, where it has one. */
  readonly judge: () => Judge | undefined;
};

/* How often the commands running under an agent are looked up. */
const commandsEveryMs = 2000;

export type AgentSessionEvents = Omit<SessionEvents, "binding"> & {
  readonly binding: (patch: Partial<Omit<AgentBinding, "kind" | "agentId">>) => void;
  /** Items of the conversation, new or changed, to keep at their places. */
  readonly keep: (items: readonly { readonly position: number; readonly item: Item }[]) => void;
};

const keepEveryMs = 1000;

const offeredWithinMs = 3000;

const offeredEveryMs = 50;

/** How many of the owner's last messages the judge reads. */
const wantedMost = 3;

export type AgentSessionInit = {
  readonly tabId: string;
  readonly cwd: string;
  readonly binding: AgentBinding;
  /** What the program that opened the tab asked the agent to work by. */
  readonly instructions?: string | undefined;
  readonly queue: queueOps.Queue;
  readonly draft: Draft;
  /** The conversation deskd kept, read when it is first needed. */
  readonly kept: () => readonly Item[];
};

type StartedWith = { readonly model: string | undefined; readonly effort: string | undefined };

type Live = { readonly link: AgentLink; readonly sessionId: string; readonly images: boolean; readonly with: StartedWith };

type Phase =
  | { readonly kind: "closed" }
  | { readonly kind: "starting"; readonly ready: Promise<Live | undefined> }
  | { readonly kind: "open"; readonly live: Live }
  | { readonly kind: "failed"; readonly reason: string; readonly signIn: boolean };

const authRequired = -32_000;

const handshakeMs = 60_000;

/* An agent over ACP takes no system prompt: a tab's instructions lead the
   first prompt of each new session, as a block of their own. */
const instructionsBlock = (instructions: string): ContentBlock => ({
  type: "text",
  text: `Instructions for this whole session, from the program that opened it:\n\n${instructions}`,
});

const promptOf = (text: string, images: readonly OutgoingImage[]): ContentBlock[] => [
  ...images.map((image): ContentBlock => ({ type: "image", mimeType: image.mediaType, data: Buffer.from(image.data).toString("base64") })),
  ...(text === "" ? [] : [{ type: "text" as const, text }]),
];

const endings: Readonly<Record<StopReason, string>> = {
  end_turn: "",
  cancelled: "",
  max_tokens: "The turn ended at the model's output limit.",
  max_turn_requests: "The turn ended at the agent's limit of requests per turn.",
  refusal: "The model refused to go on.",
};

const isAuthError = (error: unknown): boolean => error instanceof RequestError && error.code === authRequired;

const handshake = (): { readonly cancellationSignal: AbortSignal; readonly stopWaitingOnCancel: true } => ({
  cancellationSignal: AbortSignal.timeout(handshakeMs),
  stopWaitingOnCancel: true,
});

const quietly = (task: Promise<unknown>): Promise<void> =>
  task.then(
    () => undefined,
    () => undefined,
  );

export const createAgentSession = (context: AgentSessionContext, init: AgentSessionInit, events: AgentSessionEvents): Session => {
  const keepImage = (mediaType: string, data: Uint8Array): string => context.images.put(mediaType, data).file;
  const kept = { recalled: false, whole: false, changed: new Set<string>(), timer: undefined as NodeJS.Timeout | undefined };

  /* Written a moment after it changes, and only once the conversation is whole
     here: one the agent is still replaying would be kept in part. */
  const keepChanged = (): void => {
    clearTimeout(kept.timer);
    kept.timer = undefined;
    if (!kept.whole || kept.changed.size === 0) {
      return;
    }
    const items = transcript.items().flatMap((item, position) => (kept.changed.has(item.id) ? [{ position, item }] : []));
    kept.changed.clear();
    events.keep(items);
  };

  const keepSoon = (): void => {
    if (kept.timer === undefined) {
      kept.timer = setTimeout(keepChanged, keepEveryMs);
      kept.timer.unref();
    }
  };

  const transcript = createTranscript(keepImage, (id) => {
    kept.changed.add(id);
    keepSoon();
  });

  /** The conversation as deskd kept it, if it did, before anything reads or adds to it. */
  const recall = (): void => {
    if (kept.recalled) {
      return;
    }
    kept.recalled = true;
    const items = init.kept();
    if (items.length > 0) {
      transcript.restore(items);
      kept.whole = true;
    }
  };

  const self: {
    phase: Phase;
    working: boolean;
    held: boolean;
    sessionId: string | undefined;
    wantedModel: string | undefined;
    wantedEffort: string | undefined;
    mode: string;
    reasoning: Reasoning | undefined;
    reported: Reported;
    liveness: pulse.Liveness | undefined;
    tasks: Tasks;
    contextUsage: { readonly used: number; readonly max: number } | undefined;
    slash: readonly string[];
    queue: queueOps.Queue;
    draft: Draft;
    skipReplay: boolean;
    interruptedAtLoad: boolean;
    commands: Runs;
    procs: readonly Proc[];
    watching: NodeJS.Timeout | undefined;
    instructionsDue: boolean;
  } = {
    phase: { kind: "closed" },
    working: false,
    held: false,
    sessionId: init.binding.sessionId,
    wantedModel: init.binding.model,
    wantedEffort: init.binding.effort,
    mode: init.binding.permissionMode ?? "default",
    reasoning: undefined,
    reported: nothingReported,
    liveness: undefined,
    tasks: [],
    contextUsage: undefined,
    slash: [],
    queue: init.queue,
    draft: init.draft,
    skipReplay: false,
    interruptedAtLoad: init.binding.running,
    commands: [],
    procs: [],
    watching: undefined,
    instructionsDue: false,
  };

  const agentName = (): string => context.agent()?.name ?? init.binding.agentId;

  /** The agent, when this tab's model and effort are given on its command line. */
  const flagged = (): KnownAgent | undefined => {
    const agent = context.agent();
    return agent !== undefined && byFlags(agent, init.binding.permissionMode) ? agent : undefined;
  };

  const startsWith = (): StartedWith => {
    const agent = flagged();
    return {
      model: agent?.modelFlag === undefined ? undefined : self.wantedModel,
      effort: agent?.effortFlag === undefined ? undefined : (self.wantedEffort ?? agent.effort),
    };
  };

  /** The efforts a tab started with flags may take: those its agent told of. */
  const flagEfforts = (): readonly string[] => (flagged()?.effortFlag === undefined ? [] : (self.reasoning?.efforts ?? []));

  const effortShown = (): string | undefined => {
    if (openLive() === undefined) {
      return self.wantedEffort ?? context.agent()?.effort;
    }
    return self.reported.effort?.current ?? (isDue() ? startsWith().effort : (self.reasoning?.effort ?? startsWith().effort));
  };

  const state = (): ClaudeTabState =>
    create(ClaudeTabStateSchema, {
      ...claudeTabState({
        tabId: init.tabId,
        sessionId: self.sessionId,
        turn: turn(),
        model: self.reported.model?.value ?? self.wantedModel,
        effort: effortShown(),
        permissionMode: trusting(init.binding.permissionMode) || context.judge() !== undefined ? self.mode : undefined,
        context: self.contextUsage,
        mcpServers: [],
        tasks: self.tasks,
        queue: self.queue,
        draft: self.draft,
        failure: self.phase.kind === "failed" ? self.phase.reason : undefined,
        slashCommands: self.slash,
        suggestion: "",
        liveness: self.liveness,
        background: [],
        runs: self.commands,
      }),
      provider: self.reported.provider ?? "",
      signIn: self.phase.kind === "failed" && self.phase.signIn ? (context.agent()?.signIn ?? "") : "",
    });

  const emitState = (): void => {
    events.state(state());
  };

  const sameCommands = (next: Runs): boolean =>
    next.length === self.commands.length && next.every((run, at) => run.id === self.commands[at]?.id);

  /* The commands running under the agent's process, looked up while it runs. */
  const lookCommands = async (pid: number): Promise<void> => {
    const procs = await context.processes();
    self.procs = procs;
    const next = commandsUnder(procs, pid, context.now());
    if (!sameCommands(next)) {
      self.commands = next;
      emitState();
    }
  };

  const watchCommands = (link: AgentLink): void => {
    clearInterval(self.watching);
    const pid = link.pid;
    if (pid === undefined) {
      return;
    }
    self.watching = setInterval(() => {
      lookCommands(pid).catch((error: unknown) => {
        context.log(`agent tab ${init.tabId}: commands not read: ${describe(error)}`);
      });
    }, commandsEveryMs);
    self.watching.unref();
  };

  const unwatchCommands = (): void => {
    clearInterval(self.watching);
    self.watching = undefined;
    if (self.commands.length > 0) {
      self.commands = [];
      emitState();
    }
  };

  const permissions = createPermissions({
    unasked: trusting(init.binding.permissionMode),
    judge: () => {
      const judge = self.mode === "auto" ? context.judge() : undefined;
      return judge === undefined
        ? undefined
        : {
            name: judge.name,
            notes: (context.agent()?.judge?.notes ?? []).map((folder) => join(homedir(), folder)),
            decide: (action) => judge.decide({ ...action, folder: init.cwd, wanted: transcript.prompts().slice(0, wantedMost).toReversed() }),
          };
    },
    prompted: () => transcript.prompts().length,
    transcript,
    item: events.item,
    changed: (waiting) => {
      events.waiting(waiting);
      emitState();
    },
    now: context.now,
  });

  const turn = (): "starting" | "idle" | "working" | "waiting" | "failed" => {
    switch (self.phase.kind) {
      case "failed": {
        return "failed";
      }
      case "starting": {
        return "starting";
      }
      case "closed":
      case "open": {
        if (permissions.waiting()) {
          return "waiting";
        }
        return self.working ? "working" : "idle";
      }
    }
  };

  const line = (kind: "notice" | "interrupted", text: string): void => {
    events.item(transcript.put(randomUUID(), "", { case: kind, value: text }, context.now()));
  };

  const setWorking = (working: boolean): void => {
    if (self.working !== working) {
      self.working = working;
      self.liveness = working ? pulse.begin(context.now()) : undefined;
      events.binding({ running: working });
    }
  };

  const hasFailed = (): boolean => self.phase.kind === "failed";

  const failureReason = (): string => (self.phase.kind === "failed" ? self.phase.reason : "The agent did not start");

  const openLive = (): Live | undefined => (self.phase.kind === "open" ? self.phase.live : undefined);

  /** Whether the agent runs with another model or effort than the tab is to have, which only a start gives it. */
  const isDue = (): boolean => {
    const live = openLive();
    const wanted = startsWith();
    return live !== undefined && (live.with.effort !== wanted.effort || (self.reported.configId === undefined && live.with.model !== wanted.model));
  };

  const processGone = (why: string): void => {
    if (self.working) {
      line("interrupted", why);
    }
    setWorking(false);
    permissions.cancelAll();
  };

  const fail = (reason: string, signIn: boolean): void => {
    // A turn that cannot run is not running: nothing to carry on after a restart.
    events.binding({ running: false });
    const live = openLive();
    self.phase = { kind: "failed", reason, signIn };
    unwatchCommands();
    processGone("The agent stopped during this turn.");
    live?.link.close();
    context.log(`agent tab ${init.tabId} refused: ${reason.split("\n")[0] ?? ""}`);
    emitState();
  };

  const judge = (reported: Reported): boolean => {
    self.reported = reported;
    if (reported.model !== undefined && isAnthropic(reported.model)) {
      fail(anthropicRefusal(agentName(), reported.model), false);
      return false;
    }
    return true;
  };

  const applyConfig = (options: readonly SessionConfigOption[] | null | undefined): void => {
    const reported = reportedOf(options);
    if (reported !== nothingReported && judge(reported)) {
      emitState();
    }
  };

  /* An agent that reports its model the older way (Kiro's `models`), when it
     reports none through config options. */
  const applyLegacy = (response: unknown): void => {
    const legacy = legacyModelsOf(response);
    if (self.reported === nothingReported && legacy !== nothingReported && judge(legacy)) {
      emitState();
    }
  };

  const updates = createUpdates(
    transcript,
    {
      item: events.item,
      delta: (itemId, text) => {
        events.delta(itemId, text);
      },
      living: (update) => {
        if (self.liveness !== undefined) {
          self.liveness = update(self.liveness);
          emitState();
        }
      },
      tasks: (tasks) => {
        self.tasks = tasks;
        emitState();
      },
      config: applyConfig,
      context: (used, max) => {
        self.contextUsage = { used, max };
        emitState();
      },
      commands: (names) => {
        self.slash = names;
        emitState();
      },
      title: events.name,
      notice: (text) => {
        line("notice", text);
      },
    },
    context.now,
  );

  const sendHead = (live: Live): void => {
    if (self.held || self.working || openLive() !== live) {
      return;
    }
    const [head, rest] = queueOps.takeHead(self.queue);
    if (head === undefined) {
      return;
    }
    self.queue = rest;
    events.queue(self.queue);
    push(live, head.text, outgoingOf(head.images));
  };

  const turnEnded = (live: Live, stopReason: StopReason): void => {
    setWorking(false);
    const ending = endings[stopReason];
    if (ending !== "") {
      line("notice", ending);
    }
    events.turnFinished();
    emitState();
    if (isDue()) {
      current().then(sendHead, (error: unknown) => {
        context.log(`agent tab ${init.tabId}: not started again: ${describe(error)}`);
      });
    } else {
      sendHead(live);
    }
  };

  const signInReason = (): string => `${agentName()} needs you to sign in`;

  const push = (live: Live, text: string, images: readonly OutgoingImage[]): void => {
    const keys = images.map((image) => keepImage(image.mediaType, image.data));
    updates.breakRun();
    events.item(transcript.put(randomUUID(), "", { case: "userText", value: text }, context.now(), keys));
    setWorking(true);
    emitState();
    const instructions = self.instructionsDue && init.instructions !== undefined && init.instructions !== "" ? [instructionsBlock(init.instructions)] : [];
    self.instructionsDue = false;
    const prompt = [...instructions, ...promptOf(text, live.images ? images : [])];
    live.link.agent.request("session/prompt", { sessionId: live.sessionId, prompt }).then(
      (response) => {
        if (openLive() === live) {
          turnEnded(live, response.stopReason);
        }
      },
      (error: unknown) => {
        if (openLive() !== live) {
          return;
        }
        if (isAuthError(error)) {
          fail(signInReason(), true);
          return;
        }
        line("notice", `The turn failed: ${describe(error)}`);
        turnEnded(live, "end_turn");
      },
    );
  };

  const outgoingOf = (attachments: readonly queueOps.Attachment[]): readonly OutgoingImage[] =>
    attachments.flatMap((attachment) =>
      attachment.mediaType === "image/png" ||
      attachment.mediaType === "image/jpeg" ||
      attachment.mediaType === "image/gif" ||
      attachment.mediaType === "image/webp"
        ? [{ mediaType: attachment.mediaType, data: context.images.bytes(attachment) }]
        : [],
    );

  const bindSession = (sessionId: string): void => {
    if (sessionId !== self.sessionId) {
      self.sessionId = sessionId;
      events.binding({ sessionId });
    }
  };

  /* The session the tab is to go on with; none when it could not be loaded into
     an agent that spends its flags on the first session it opens. */
  const openSession = async (link: AgentLink, initialized: InitializeResponse): Promise<string | undefined> => {
    const previous = self.sessionId;
    if (previous !== undefined && initialized.agentCapabilities?.loadSession === true) {
      self.skipReplay = transcript.items().length > 0;
      try {
        const loaded = await link.agent.request("session/load", { sessionId: previous, cwd: init.cwd, mcpServers: [] });
        applyConfig(loaded.configOptions);
        applyLegacy(loaded);
        return previous;
      } catch (error) {
        if (isAuthError(error)) {
          throw error;
        }
        line("notice", `${agentName()} could not reload the earlier session (${describe(error)}); this is a new one.`);
        context.log(`agent tab ${init.tabId}: session ${previous} not loaded: ${describe(error)}${error instanceof RequestError ? ` ${JSON.stringify(error.data)}` : ""}`);
        self.sessionId = undefined;
        if (startsWith().model !== undefined || startsWith().effort !== undefined) {
          return undefined;
        }
      } finally {
        self.skipReplay = false;
        updates.breakRun();
      }
    } else if (previous !== undefined) {
      line("notice", `${agentName()} cannot reload earlier sessions; this is a new one.`);
    }
    const created = await link.agent.request("session/new", { cwd: init.cwd, mcpServers: [] }, handshake());
    applyConfig(created.configOptions);
    applyLegacy(created);
    self.instructionsDue = true;
    return created.sessionId;
  };

  const switchTo = async (link: AgentLink, sessionId: string, configId: string, value: string): Promise<void> => {
    const changed = await link.agent.request("session/set_config_option", { sessionId, configId, value });
    applyConfig(changed.configOptions);
  };

  /* Kiro lists its models in the background: a session opened while it starts
     may tell of them a moment later. */
  const offered = async (model: string): Promise<void> => {
    const until = Date.now() + offeredWithinMs;
    while (!self.reported.choices.some((choice) => choice.value === model) && Date.now() < until && !hasFailed()) {
      await delay(offeredEveryMs);
    }
  };

  /* The model first: another one takes other efforts, and starts at its own. */
  const chooseWanted = async (link: AgentLink, sessionId: string, model: string | undefined): Promise<void> => {
    const { configId, model: present, choices } = self.reported;
    const wanted = choices.find((choice) => choice.value === model);
    if (configId !== undefined && wanted !== undefined && present?.value !== wanted.value && !isAnthropic(wanted)) {
      await switchTo(link, sessionId, configId, wanted.value);
    }
    const { effort } = self.reported;
    const level = self.wantedEffort ?? context.agent()?.effort;
    if (effort !== undefined && level !== undefined && effort.current !== level && effort.choices.includes(level)) {
      await switchTo(link, sessionId, effort.configId, level);
    }
  };

  const start = async (): Promise<Live | undefined> => {
    recall();
    await context.known();
    const agent = context.agent();
    if (agent === undefined) {
      fail(`${init.binding.agentId} is no longer a configured agent`, false);
      return undefined;
    }
    if (agent.path === undefined) {
      fail(`${agent.name} (${agent.command}) was not found on deskd's PATH`, false);
      return undefined;
    }
    const sessionOf: { id: string | undefined } = { id: self.sessionId };
    const startedWith = startsWith();
    self.reasoning = undefined;
    self.reported = nothingReported;
    const link = connectAgent(
      {
        path: agent.path,
        args: argsFor(agent, { ...startedWith, permissionMode: init.binding.permissionMode }),
        cwd: init.cwd,
        env: context.env,
      },
      {
        update: (notification) => {
          if (notification.sessionId === sessionOf.id && !self.skipReplay) {
            updates.apply(notification.update);
          }
        },
        metadata: (params) => {
          const reasoning = reasoningOf(params);
          if (reasoning !== undefined) {
            self.reasoning = reasoning;
            emitState();
          }
        },
        permission: permissions.ask,
        stderr: (text) => {
          context.log(`agent tab ${init.tabId} stderr: ${text}`);
        },
        ended: (why) => {
          context.log(`agent tab ${init.tabId}: ${agent.name} ${why}`);
          if (openLive()?.link === link) {
            self.phase = { kind: "closed" };
            unwatchCommands();
            processGone("The agent stopped during this turn.");
            emitState();
          }
        },
      },
    );
    try {
      const initialized = await link.agent.request(
        "initialize",
        {
          protocolVersion: PROTOCOL_VERSION,
          clientCapabilities: { fs: { readTextFile: false, writeTextFile: false }, terminal: false },
          clientInfo: { name: "desk", version: "0.1.0" },
        },
        handshake(),
      );
      const fresh = self.sessionId === undefined;
      const sessionId = await openSession(link, initialized);
      if (sessionId === undefined) {
        link.close();
        return await start();
      }
      sessionOf.id = sessionId;
      if (hasFailed()) {
        link.close();
        return undefined;
      }
      bindSession(sessionId);
      const model = self.wantedModel ?? (fresh || self.instructionsDue ? agent.model : undefined);
      if (model !== undefined && agent.liveArgs !== undefined && flagged() === undefined) {
        await offered(model);
      }
      await chooseWanted(link, sessionId, model);
      if (hasFailed()) {
        link.close();
        return undefined;
      }
      const live: Live = { link, sessionId, images: initialized.agentCapabilities?.promptCapabilities?.image === true, with: startedWith };
      self.phase = { kind: "open", live };
      kept.whole = true;
      keepSoon();
      watchCommands(live.link);
      context.log(`agent tab ${init.tabId}: ${agent.name} session ${sessionId} open${self.reported.model === undefined ? "" : `, model ${self.reported.model.value}`}`);
      if (self.interruptedAtLoad) {
        self.interruptedAtLoad = false;
        line("interrupted", "deskd stopped during this turn.");
        events.binding({ running: false });
      }
      emitState();
      return live;
    } catch (error) {
      link.close();
      if (!hasFailed()) {
        fail(isAuthError(error) ? signInReason() : `${agent.name} did not start: ${describe(error)}`, isAuthError(error));
      }
      return undefined;
    }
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

  /**
   * The agent as the tab is to have it now. One that takes its model or effort
   * only at its start is started again on the same conversation, unless it is at
   * work or a command it left running would end with it: then after that.
   */
  const current = async (): Promise<Live> => {
    const target = await live();
    if (!isDue() || self.working || self.commands.length > 0) {
      return target;
    }
    self.phase = { kind: "closed" };
    unwatchCommands();
    target.link.close();
    return live();
  };

  const notHere = (what: string): RefusedError => new RefusedError("invalid", `${agentName()} tabs have no ${what}`);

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

  return {
    state,
    history: () => {
      recall();
      return kept.whole || (self.sessionId === undefined && !self.interruptedAtLoad) ? Promise.resolve() : quietly(live());
    },
    items: () => {
      recall();
      return transcript.items();
    },
    prompts: () => {
      recall();
      return Promise.resolve(transcript.prompts());
    },
    send: async (text, images) => {
      const target = await current();
      if (images.length > 0 && !target.images) {
        throw new RefusedError("invalid", `${agentName()} does not take images`);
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
      push(target, text, images);
      return "";
    },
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
      permissions.cancelAll();
      await target.link.agent.notify("session/cancel", { sessionId: target.sessionId });
      line("interrupted", "Interrupted by the owner.");
    },
    answer: (requestId: string, answer: Answer) => {
      permissions.answer(requestId, answer);
    },
    setPermissionMode: (mode) => {
      if (trusting(init.binding.permissionMode)) {
        return Promise.reject(new RefusedError("failedPrecondition", "The program that opened this tab lets its tools run unasked"));
      }
      if (context.judge() === undefined) {
        return Promise.reject(notHere("permission modes"));
      }
      if (mode !== "default" && mode !== "auto") {
        return Promise.reject(new RefusedError("invalid", `${agentName()} tabs ask, or run on auto`));
      }
      self.mode = mode;
      events.binding({ permissionMode: mode });
      emitState();
      return Promise.resolve();
    },
    setModel: async (value) => {
      const target = await live();
      const { configId, choices } = self.reported;
      const choice = choices.find((each) => each.value === value);
      if (choice === undefined || (configId === undefined && flagged()?.modelFlag === undefined)) {
        throw new RefusedError("invalid", `${agentName()} does not offer ${value}`);
      }
      if (isAnthropic(choice)) {
        throw new RefusedError("failedPrecondition", anthropicRefusal(agentName(), choice).split("\n")[0] ?? "");
      }
      self.wantedModel = value;
      events.binding({ model: value });
      await (configId === undefined ? current() : chooseWanted(target.link, target.sessionId, value));
      emitState();
    },
    setEffort: async (value) => {
      const target = await live();
      const { effort } = self.reported;
      const choices = effort?.choices ?? flagEfforts();
      if (!choices.includes(value)) {
        throw choices.length === 0 ? notHere("effort setting for this model") : new RefusedError("invalid", `${agentName()} does not take the effort ${value}`);
      }
      self.wantedEffort = value;
      events.binding({ effort: value });
      emitState();
      await (effort === undefined ? current() : chooseWanted(target.link, target.sessionId, undefined));
    },
    models: async (): Promise<readonly ModelInfo[]> => {
      await live();
      return self.reported.choices
        .filter((choice) => !isAnthropic(choice))
        .map((choice) => ({ value: choice.value, displayName: choice.name, description: "", supportedEffortLevels: (choice.efforts ?? flagEfforts()).flatMap((each) => asEffort(each) ?? []) }));
    },
    rewind: () => Promise.reject(notHere("a way back")),
    reconnectMcp: () => Promise.reject(notHere("MCP servers")),
    toggleMcp: () => Promise.reject(notHere("MCP servers")),
    saveDraft: (draft) => {
      self.draft = draft;
      events.draft(draft);
      emitState();
    },
    ensureStarted: () => {
      if (self.phase.kind === "closed") {
        live().catch((error: unknown) => {
          context.log(`agent tab ${init.tabId}: not started: ${describe(error)}`);
        });
      }
    },
    usage: () => Promise.resolve(undefined),
    isOpen: () => self.phase.kind === "open",
    isWorking: () => self.working,
    restate: emitState,
    flushQueue: () => {
      const target = openLive();
      if (target !== undefined) {
        sendHead(target);
      }
    },
    readRunOutput: (): Promise<RunOutput> => Promise.reject(notHere("runs")),
    stopRun: (runId) => {
      const pid = Number(runId.replace(/^proc:/u, ""));
      if (!runId.startsWith("proc:") || !self.commands.some((run) => run.id === runId)) {
        return Promise.reject(notHere("runs"));
      }
      for (const each of treeOf(self.procs, pid)) {
        context.kill(each);
      }
      return Promise.resolve();
    },
    close: () => {
      const target = openLive();
      self.phase = { kind: "closed" };
      unwatchCommands();
      processGone("The tab was closed during this turn.");
      keepChanged();
      target?.link.close();
    },
  };
};
