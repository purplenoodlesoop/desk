import { runFile } from "./host/run.ts";
import { parsePs } from "./agent/commands.ts";
import type {
  AccountInfo,
  ModelInfo,
  SDKControlGetUsageResponse,
  SDKRateLimitInfo,
  SDKSessionInfo,
} from "@anthropic-ai/claude-agent-sdk";
import { stat, writeFile, mkdir } from "node:fs/promises";
import { randomUUID } from "node:crypto";
import { isRemote } from "./layout/remote.ts";
import { basename, isAbsolute, join } from "node:path";
import * as attention from "./attention.ts";
import { createJudge, type Judge } from "./agent/judge.ts";
import { createAgentSession } from "./agent/session.ts";
import { loadAgents, type KnownAgent } from "./agent/registry.ts";
import { createSession, type Session } from "./claude/session.ts";
import type { Sdk } from "./claude/sdk.ts";
import { agentEnvironment, type Environment } from "./gate/environment.ts";
import { judgeSignIn, unknownSignIn } from "./gate/sign-in.ts";
import type { Bus } from "./events/bus.ts";
import { readAuthStatus } from "./host/auth-status.ts";
import type { Images } from "./host/images.ts";
import { describe, type Log } from "./host/log.ts";
import { toRest, type SessionNow } from "./host/rest.ts";
import { byProgram, mayUpdate, resumeText, toResume } from "./host/update.ts";
import { createModelList, offeredModels, readModels, rememberModel, writeModels } from "./host/models.ts";
import type { Paths } from "./host/paths.ts";
import type { Edge } from "./layout/tree.ts";
import * as layout from "./layout/workspace.ts";
import { receiveFile, type Piece } from "./host/files.ts";
import { RefusedError } from "./refused.ts";
import { activityOfTurn, displayName, statusSnapshot, workspaceSnapshot } from "./rpc/convert.ts";
import { RunStatus, TurnState } from "./gen/desk/v1/claude_pb.js";
import { Activity, type WorkspaceSnapshot } from "./gen/desk/v1/workspace_pb.js";
import type { HeldTerminal, Shells } from "./shell/shells.ts";
import type { Draft, Store, Stored } from "./state/store.ts";
import { applyRateLimit, applyUsageReport, emptyUsage, lift, nextLift, sendsStopped } from "./status/usage.ts";
import { keepTabs, recordTurn, shareOf } from "./status/spend.ts";
import { search, type Hit } from "./claude/search.ts";
import { judgeRateLimit } from "./gate/limit.ts";
import { probeModels, probeUsage, type ProbeDeps } from "./status/probe.ts";

export type DeskDeps = {
  readonly store: Store;
  readonly bus: Bus;
  readonly sdk: Sdk;
  readonly env: Environment;
  /** Where agents' commands are looked for; read again whenever agents are. */
  readonly agentPath: () => readonly string[];
  readonly shell: string;
  /** Where the shells are held, so they outlive deskd. */
  readonly shells: Shells;
  readonly claude: () => Promise<string | undefined>;
  /** Whether deskd signs Claude in with its own subscription token, from a file. */
  readonly ownToken: boolean;
  readonly images: Images;
  readonly paths: Paths;
  readonly log: Log;
  readonly now: () => Date;
  /** The model and effort a Claude tab without its own choice runs on. */
  readonly claudeDefaults?: { readonly model: string | undefined; readonly effort: string | undefined };
};

/** What a program opening a tab may add (see the spec's Labeled sessions). */
export type OpenOptions = {
  readonly labels?: layout.Labels;
  readonly instructions?: string;
  readonly model?: string;
  readonly permissionMode?: string;
  readonly effort?: string;
  readonly cwd?: string;
  readonly prompt?: string;
};

export type OpenWhat =
  | { readonly kind: "newClaude" }
  | { readonly kind: "attachClaude"; readonly sessionId: string }
  | { readonly kind: "newShell"; readonly command: string | undefined }
  | { readonly kind: "newAgent"; readonly agentId: string };

export type Desk = ReturnType<typeof createDesk>;

const usagePollMs = 10 * 60 * 1000;
/* While sends are stopped: a limit may be reset ahead of its time. */
const stoppedPollMs = 60 * 1000;

const signInCheckMs = 60 * 60 * 1000;

const agentsCheckMs = 60 * 1000;

const restCheckMs = 30 * 1000;

const emptyDraft: Draft = { text: "", images: [] };

/* A tab as a program asked for it: its labels, instructions, folder, and the
 model and permission mode its session starts with. */
/* Label keys are plain names: anything else could be read as something else
   on its way through JSON and objects (a key named __proto__, say). */
const labelKey = /^[A-Za-z0-9][A-Za-z0-9_.-]{0,63}$/u;

const checkLabels = (labels: layout.Labels): layout.Labels => {
  const bad = Object.keys(labels).find((key) => !labelKey.test(key));
  if (bad !== undefined) {
    throw new RefusedError("invalid", `A label's key is a plain name of letters, digits, ".", "_" or "-", not ${JSON.stringify(bad)}`);
  }
  return labels;
};

const withOptions = (tab: layout.Tab, options: OpenOptions): layout.Tab => {
  const model = options.model === "" ? undefined : options.model;
  const permissionMode = options.permissionMode === "" ? undefined : options.permissionMode;
  const effort = options.effort === "" ? undefined : options.effort;
  const binding: layout.Binding = ((): layout.Binding => {
    switch (tab.binding.kind) {
      case "claude": {
        return {
          ...tab.binding,
          model: model ?? tab.binding.model,
          effort: effort ?? tab.binding.effort,
          permissionMode: permissionMode ?? tab.binding.permissionMode,
        };
      }
      case "agent": {
        return {
          ...tab.binding,
          model: model ?? tab.binding.model,
          effort: effort ?? tab.binding.effort,
          permissionMode: permissionMode ?? tab.binding.permissionMode,
        };
      }
      case "shell": {
        return tab.binding;
      }
    }
  })();
  const labels = Object.fromEntries(Object.entries(checkLabels(options.labels ?? {})).filter(([, value]) => value !== ""));
  return {
    ...tab,
    binding,
    ...(Object.keys(labels).length === 0 ? {} : { labels }),
    ...(options.instructions === undefined || options.instructions === "" ? {} : { instructions: options.instructions }),
    ...(options.cwd === undefined || options.cwd === "" ? {} : { cwd: options.cwd }),
  };
};


export const createDesk = (deps: DeskDeps) => {
  const self = {
    stored: deps.store.load(),
    sessions: new Map<string, Session>(),
    agentSessions: new Map<string, Session>(),
    judges: new Map<string, Judge>(),
    agents: [] as readonly KnownAgent[],
    /** Model ids typed into a picker that Claude Code does not list yet. */
    models: readModels(join(deps.paths.home, "models.json")),
    terminals: new Map<string, HeldTerminal>(),
    /** The agent tabs whose conversation deskd keeps. */
    kept: new Set(deps.store.conversations.tabs()),
    signals: new Map<string, attention.Signals>(),
    activities: new Map<string, Activity>(),
    /** Since when each program's idle session has been idle. */
    idleSince: new Map<string, number>() as ReadonlyMap<string, number>,
    view: attention.noView,
    usage: emptyUsage,
    signIn: unknownSignIn,
    plan: undefined as string | undefined,
    stopping: false,
    usagePolled: false,
    liftTimer: undefined as NodeJS.Timeout | undefined,
  };

  /* What a starting session needs and deskd reads only as it starts: one
     asked for before then (a turn a restart cut, a program that was waiting
     for deskd) waits for it, and is never refused for deskd's own sake. */
  const firstRead = { signIn: Promise.withResolvers<true>(), agents: Promise.withResolvers<true>() };

  const background =
    (task: () => Promise<void>) =>
    (): void => {
      task().catch((error: unknown) => {
        deps.log(`background task failed: ${describe(error)}`);
      });
    };

  const save = (stored: Stored): void => {
    self.stored = stored;
    deps.store.save(stored);
  };

  const markOf = (tabId: string): attention.Mark => attention.markOf(self.signals.get(tabId) ?? attention.quiet);

  const activityOf = (tabId: string): Activity => self.activities.get(tabId) ?? Activity.IDLE;

  const agentEnv = (): Environment => agentEnvironment(deps.env, deps.agentPath());

  const agentOf = (agentId: string): KnownAgent | undefined => self.agents.find((agent) => agent.id === agentId);

  const snapshot = (): WorkspaceSnapshot => workspaceSnapshot(self.stored.workspace, markOf, activityOf, self.agents, (tabId) => self.kept.has(tabId));

  const publishWorkspace = (): void => {
    deps.bus.publish({ case: "workspace", value: snapshot() });
  };

  const noteActivity = (tabId: string, turn: TurnState, backgroundRunning: boolean): void => {
    /* Sessions closed by deskd stopping did not end their turns: a program
       reading the stream must not hear them go idle (see `resumeInterrupted`). */
    if (self.stopping) {
      return;
    }
    const next = activityOfTurn(turn, backgroundRunning);
    if (activityOf(tabId) !== next) {
      self.activities.set(tabId, next);
      publishWorkspace();
    }
  };

  /** The weekly limit's window: named by when it resets, with the share used. */
  const week = (): { readonly name: string | undefined; readonly utilization: number } => {
    const window = self.usage.windows.get("seven_day");
    return { name: window?.resetsAt?.toISOString(), utilization: window?.utilization ?? 0 };
  };

  const weekShareOf = (tabId: string): number => {
    const { name, utilization } = week();
    return shareOf(self.stored.spends, tabId, name, utilization);
  };

  /* Every Claude tab shows its share of the week, which moves with the limit
     and with any tab's spending. */
  const restateClaudeTabs = (): void => {
    for (const session of self.sessions.values()) {
      session.restate();
    }
  };

  const spent = (tabId: string, total: number, resumed: boolean): void => {
    const name = week().name ?? "";
    save({ ...self.stored, spends: recordTurn(self.stored.spends, tabId, total, resumed, name) });
    restateClaudeTabs();
  };

  const publishStatus = (): void => {
    deps.bus.publish({ case: "status", value: statusSnapshot(self.usage, self.signIn, self.plan, deps.now()) });
    restateClaudeTabs();
  };

  const apply = (change: layout.Change, rest: Partial<Pick<Stored, "drafts" | "queues">> = {}): void => {
    if (!change.ok) {
      switch (change.refusal.kind) {
        case "notFound": {
          throw new RefusedError("notFound", `No such ${change.refusal.what}`);
        }
        case "invalid": {
          throw new RefusedError("invalid", change.refusal.reason);
        }
      }
    }
    save({ ...self.stored, ...rest, workspace: change.workspace });
    publishWorkspace();
    return undefined;
  };

  const quietly = (change: layout.Change): boolean => {
    if (!change.ok) {
      return false;
    }
    save({ ...self.stored, workspace: change.workspace });
    return true;
  };

  const tabOrThrow = (tabId: string): layout.Tab => {
    const tab = layout.findTab(self.stored.workspace, tabId);
    if (tab === undefined) {
      throw new RefusedError("notFound", "No such tab");
    }
    return tab;
  };

  const projectOfTab = (tabId: string): layout.Project => {
    const project = layout.projectOfTab(self.stored.workspace, tabId);
    if (project === undefined) {
      throw new RefusedError("notFound", "No such tab");
    }
    return project;
  };

  const updateSignals = (tabId: string, update: (signals: attention.Signals) => attention.Signals): void => {
    const before = self.signals.get(tabId) ?? attention.quiet;
    const after = update(before);
    if (before.pendingSince === after.pendingSince && before.unseenSince === after.unseenSince) {
      return;
    }
    self.signals.set(tabId, after);
    const [was, now] = [attention.markOf(before), attention.markOf(after)];
    publishWorkspace();
    const tab = layout.findTab(self.stored.workspace, tabId);
    if (tab !== undefined && attention.shouldNotify(was, now, self.view)) {
      const project = projectOfTab(tabId);
      deps.bus.publish({
        case: "notify",
        value: {
          tabId,
          title: displayName(tab),
          body: `${who(tab)} ${now.kind === "needsYou" ? "needs you" : "finished"} in ${project.name}`,
        },
      });
    }
  };

  const who = (tab: layout.Tab): string =>
    tab.binding.kind === "agent" ? (agentOf(tab.binding.agentId)?.name ?? tab.binding.agentId) : "Claude";

  const setAutoName = (tabId: string, name: string): void => {
    const tab = layout.findTab(self.stored.workspace, tabId);
    if (tab === undefined || tab.name === name) {
      return;
    }
    if (quietly(layout.updateTab(self.stored.workspace, tabId, (each) => ({ ...each, name })))) {
      publishWorkspace();
    }
  };

  const stopTurnsEverywhere = (): void => {
    for (const session of self.sessions.values()) {
      if (session.isWorking()) {
        session.interrupt().catch((error: unknown) => {
          deps.log(`interrupt after the limit failed: ${describe(error)}`);
        });
      }
    }
  };

  const flushQueues = (): void => {
    for (const session of self.sessions.values()) {
      session.flushQueue();
    }
  };

  const scheduleLift = (): void => {
    if (self.liftTimer !== undefined) {
      clearTimeout(self.liftTimer);
      self.liftTimer = undefined;
    }
    const next = nextLift(self.usage);
    if (next === undefined) {
      return;
    }
    const delay = Math.max(0, next.getTime() - deps.now().getTime()) + 1000;
    self.liftTimer = setTimeout(() => {
      self.usage = lift(self.usage, deps.now());
      publishStatus();
      flushQueues();
      scheduleLift();
      background(pollUsage)();
    }, Math.min(delay, 2 ** 31 - 1));
    self.liftTimer.unref();
  };

  const onRateLimit = (info: SDKRateLimitInfo): void => {
    deps.log(
      `rate limit: ${info.rateLimitType ?? "unknown"} ${info.status} utilization ${String(info.utilization)} overage ${String(info.isUsingOverage ?? info.overageInUse ?? false)}`,
    );
    self.usage = applyRateLimit(self.usage, info, deps.now());
    publishStatus();
    scheduleLift();
    if (judgeRateLimit(info).kind === "stop") {
      stopTurnsEverywhere();
    }
  };

  const probeDeps: ProbeDeps = { sdk: deps.sdk, env: deps.env, claude: deps.claude, cwd: deps.paths.home, log: deps.log };

  const claudeModels = createModelList(() => (self.signIn.verdict.kind === "admitted" ? probeModels(probeDeps) : Promise.resolve(undefined)));

  const reportFromProbe = async (): Promise<SDKControlGetUsageResponse | undefined> => {
    if (self.signIn.verdict.kind !== "admitted") {
      return undefined;
    }
    const probed = await probeUsage(probeDeps);
    return probed?.report;
  };

  const isStopped = (): boolean => sendsStopped(self.usage, deps.now()).kind !== "none";

  const pollUsage = async (): Promise<void> => {
    const open = [...self.sessions.values()].find((session) => session.isOpen());
    const report = open === undefined ? await reportFromProbe() : await open.usage();
    if (report !== undefined) {
      const stopped = isStopped();
      self.usage = applyUsageReport(self.usage, report, deps.now());
      publishStatus();
      scheduleLift();
      if (stopped && !isStopped()) {
        deps.log("the limit was reset early: sends are open again");
        flushQueues();
      }
    }
  };

  const onAccount = (_account: AccountInfo): void => {
    if (!self.usagePolled) {
      self.usagePolled = true;
      setTimeout(background(pollUsage), 5000).unref();
    }
  };

  const persistBinding = (tabId: string, patch: Partial<Omit<layout.ClaudeBinding, "kind">>): void => {
    if (self.stopping) {
      return;
    }
    const tab = layout.findTab(self.stored.workspace, tabId);
    if (tab?.binding.kind !== "claude") {
      return;
    }
    const binding: layout.ClaudeBinding = { ...tab.binding, ...patch };
    const changedSession = patch.sessionId !== undefined && patch.sessionId !== tab.binding.sessionId;
    if (quietly(layout.updateTab(self.stored.workspace, tabId, (each) => ({ ...each, binding }))) && changedSession) {
      publishWorkspace();
    }
  };

  const startSession = (tab: layout.Tab, project: layout.Project): void => {
    if (tab.binding.kind !== "claude") {
      return;
    }
    const tabId = tab.id;
    const session = createSession(
      {
        sdk: deps.sdk,
        env: deps.env,
        claude: deps.claude,
        admitNew: async () => {
          await firstRead.signIn.promise;
          return self.signIn.verdict;
        },
        stopped: () => sendsStopped(self.usage, deps.now()),
        onRateLimit,
        onAccount,
        weekShare: () => weekShareOf(tabId),
        ...(deps.claudeDefaults === undefined ? {} : { defaults: deps.claudeDefaults }),
        images: deps.images,
        log: deps.log,
        now: deps.now,
      },
      {
        tabId,
        cwd: tab.cwd ?? project.folder,
        binding: tab.binding,
        queue: self.stored.queues.get(tabId) ?? [],
        draft: self.stored.drafts.get(tabId) ?? emptyDraft,
        ...(tab.instructions === undefined ? {} : { instructions: tab.instructions }),
        program: (tab.labels?.["source"] ?? "") !== "",
      },
      {
        state: (value) => {
          deps.bus.publish({ case: "claudeState", value });
          noteActivity(tabId, value.turn, value.background.length > 0);
        },
        item: (item) => {
          deps.bus.publish({ case: "item", value: { tabId, item } });
        },
        delta: (itemId, text) => {
          deps.bus.publish({ case: "textDelta", value: { tabId, itemId, text } });
        },
        historyReset: () => {
          deps.bus.publish({ case: "historyReset", value: { tabId } });
        },
        binding: (patch) => {
          persistBinding(tabId, patch);
        },
        queue: (queue) => {
          if (!self.stopping) {
            save({ ...self.stored, queues: new Map([...self.stored.queues, [tabId, queue]]) });
          }
        },
        draft: (draft) => {
          save({ ...self.stored, drafts: new Map([...self.stored.drafts, [tabId, draft]]) });
        },
        waiting: (waiting) => {
          updateSignals(tabId, (signals) => attention.pending(signals, waiting, deps.now()));
        },
        turnFinished: () => {
          updateSignals(tabId, (signals) => attention.turnFinished(signals, self.view, tabId, deps.now()));
        },
        name: (name) => {
          setAutoName(tabId, name);
        },
        spent: (total, resumed) => {
          spent(tabId, total, resumed);
        },
      },
    );
    self.sessions.set(tabId, session);
  };

  const persistAgentBinding = (tabId: string, patch: Partial<Omit<layout.AgentBinding, "kind" | "agentId">>): void => {
    if (self.stopping) {
      return;
    }
    const tab = layout.findTab(self.stored.workspace, tabId);
    if (tab?.binding.kind !== "agent") {
      return;
    }
    const binding: layout.AgentBinding = { ...tab.binding, ...patch };
    const changedSession = patch.sessionId !== undefined && patch.sessionId !== tab.binding.sessionId;
    if (quietly(layout.updateTab(self.stored.workspace, tabId, (each) => ({ ...each, binding }))) && changedSession) {
      publishWorkspace();
    }
  };

  const judgeOf = (agentId: string): Judge | undefined => {
    const spec = agentOf(agentId)?.judge;
    const known = self.judges.get(agentId);
    if (spec === undefined || known !== undefined) {
      return spec === undefined ? undefined : known;
    }
    const judge = createJudge({ agent: () => agentOf(agentId), spec, folder: join(deps.paths.home, "judge"), env: agentEnv(), log: deps.log });
    self.judges.set(agentId, judge);
    return judge;
  };

  const startAgentSession = (tab: layout.Tab, project: layout.Project): void => {
    if (tab.binding.kind !== "agent") {
      return;
    }
    const tabId = tab.id;
    const { agentId } = tab.binding;
    const session = createAgentSession(
      {
        known: () => firstRead.agents.promise,
        agent: () => agentOf(agentId),
        judge: () => judgeOf(agentId),
        env: agentEnv(),
        images: deps.images,
        log: deps.log,
        now: deps.now,
        processes: () => runFile("ps", ["-axo", "pid=,ppid=,etime=,command="], { timeout: 5000, maxBuffer: 8_388_608 }).then((ran) => parsePs(ran.stdout)),
        kill: (pid) => {
          try {
            process.kill(pid, "SIGTERM");
          } catch {
            /* Gone already. */
          }
        },
      },
      {
        tabId,
        cwd: tab.cwd ?? project.folder,
        binding: tab.binding,
        instructions: tab.instructions,
        queue: self.stored.queues.get(tabId) ?? [],
        draft: self.stored.drafts.get(tabId) ?? emptyDraft,
        kept: () => (self.kept.has(tabId) ? deps.store.conversations.read(tabId) : []),
      },
      {
        state: (value) => {
          deps.bus.publish({ case: "claudeState", value });
          noteActivity(tabId, value.turn, false);
        },
        item: (item) => {
          deps.bus.publish({ case: "item", value: { tabId, item } });
        },
        delta: (itemId, text) => {
          deps.bus.publish({ case: "textDelta", value: { tabId, itemId, text } });
        },
        historyReset: () => {
          deps.bus.publish({ case: "historyReset", value: { tabId } });
        },
        binding: (patch) => {
          persistAgentBinding(tabId, patch);
        },
        keep: (items) => {
          if (layout.findTab(self.stored.workspace, tabId) === undefined) {
            return;
          }
          deps.store.conversations.write(tabId, items);
          if (!self.kept.has(tabId)) {
            self.kept.add(tabId);
            publishWorkspace();
          }
        },
        queue: (queue) => {
          if (!self.stopping) {
            save({ ...self.stored, queues: new Map([...self.stored.queues, [tabId, queue]]) });
          }
        },
        draft: (draft) => {
          save({ ...self.stored, drafts: new Map([...self.stored.drafts, [tabId, draft]]) });
        },
        waiting: (waiting) => {
          updateSignals(tabId, (signals) => attention.pending(signals, waiting, deps.now()));
        },
        turnFinished: () => {
          updateSignals(tabId, (signals) => attention.turnFinished(signals, self.view, tabId, deps.now()));
        },
        name: (name) => {
          setAutoName(tabId, name);
        },
      },
    );
    self.agentSessions.set(tabId, session);
  };

  const refreshAgents = async (): Promise<void> => {
    const agents = await loadAgents({ file: deps.paths.agents, env: agentEnv(), log: deps.log });
    if (JSON.stringify(agents) !== JSON.stringify(self.agents)) {
      self.agents = agents;
      deps.log(`agents: ${agents.map((agent) => `${agent.id} ${agent.path ?? "not found"}`).join(", ")}`);
      publishWorkspace();
    }
  };

  const startTerminal = (tab: layout.Tab, project: layout.Project, command: string | undefined): void => {
    if (tab.binding.kind !== "shell") {
      return;
    }
    const tabId = tab.id;
    const terminal = deps.shells.attach(
      { tabId, shell: deps.shell, command, cwd: project.folder, env: deps.env },
      {
        output: (data) => {
          deps.bus.publish({ case: "shellOutput", value: { tabId, data } });
        },
        exited: (exitCode) => {
          deps.bus.publish({ case: "shellExited", value: { tabId, exitCode } });
        },
        foreground: (name) => {
          setAutoName(tabId, name);
        },
      },
    );
    self.terminals.set(tabId, terminal);
  };

  const stopTab = (tabId: string): void => {
    self.sessions.get(tabId)?.close();
    self.sessions.delete(tabId);
    self.agentSessions.get(tabId)?.close();
    self.agentSessions.delete(tabId);
    self.terminals.get(tabId)?.close();
    self.terminals.delete(tabId);
    self.signals.delete(tabId);
  };

  const sessionNow = (tab: layout.Tab): SessionNow => {
    const session = self.sessions.get(tab.id) ?? self.agentSessions.get(tab.id);
    const state = session?.isOpen() === true ? session.state() : undefined;
    return {
      id: tab.id,
      program: byProgram(tab),
      hidden: (tab.labels?.["hidden"] ?? "") !== "",
      idle:
        state?.turn === TurnState.IDLE &&
        state.queue.length === 0 &&
        state.background.length === 0 &&
        !state.runs.some((run) => run.status === RunStatus.RUNNING),
    };
  };

  /* Closed, a session starts again by itself with its next message. */
  const restIdle = (): void => {
    const { stop, since } = toRest(layout.allTabs(self.stored.workspace).map(sessionNow), self.idleSince, deps.now().getTime());
    self.idleSince = since;
    for (const tabId of stop) {
      (self.sessions.get(tabId) ?? self.agentSessions.get(tabId))?.close();
      deps.log(`tab ${tabId}: idle, its process stopped`);
    }
  };

  const withoutTabs = (tabIds: readonly string[]): Pick<Stored, "drafts" | "queues" | "spends"> => ({
    drafts: new Map([...self.stored.drafts].filter(([tabId]) => !tabIds.includes(tabId))),
    queues: new Map([...self.stored.queues].filter(([tabId]) => !tabIds.includes(tabId))),
    spends: keepTabs(
      self.stored.spends,
      new Set(layout.allTabs(self.stored.workspace).map((tab) => tab.id).filter((id) => !tabIds.includes(id))),
    ),
  });

  /** Lets go of the conversations of tabs that are gone. */
  const forgetGone = (): void => {
    const there = layout.allTabs(self.stored.workspace).map((tab) => tab.id);
    deps.store.conversations.keepOnly(there);
    self.kept = new Set([...self.kept].filter((tabId) => there.includes(tabId)));
  };

  /** Whether deskd may stop for a newer one now (see `mayUpdate`). */
  const updateReady = (): boolean =>
    mayUpdate(
      [...new Set([...self.sessions.keys(), ...self.agentSessions.keys(), ...self.signals.keys()])].map((tabId) => {
        const session = self.sessions.get(tabId) ?? self.agentSessions.get(tabId);
        const tab = layout.findTab(self.stored.workspace, tabId);
        return {
          finished: tab !== undefined && byProgram(tab) && (tab.labels?.["hidden"] ?? "") !== "",
          working: session?.isWorking() === true,
          commands: session !== undefined && session.state().background.length > 0,
          waiting: self.signals.get(tabId)?.pendingSince !== undefined,
        };
      }),
    );

  /** Tells each program tab whose turn deskd's last stop cut short to carry
      on, once: sending takes the session up again, which clears its mark. */
  const resumeInterrupted = async (): Promise<void> => {
    await Promise.all(
      toResume(layout.allTabs(self.stored.workspace)).map(async (tabId) => {
        try {
          await sessionOrThrow(tabId).send(resumeText, [], false);
          deps.log(`tab ${tabId}: its turn was cut by the restart; told to carry on`);
        } catch (error) {
          deps.log(`tab ${tabId}: could not be told to carry on: ${describe(error)}`);
        }
      }),
    );
  };

  const searchConversations = async (query: string): Promise<readonly Hit[]> => {
    if (query.trim().length === 0) {
      return [];
    }
    const conversations = await Promise.all(
      layout.allTabs(self.stored.workspace).map(async (tab) => {
        const claude = self.sessions.get(tab.id);
        if (claude !== undefined) {
          await claude.history();
          return { tabId: tab.id, items: claude.items() };
        }
        /* An agent tab's, as deskd keeps it: reading it starts no agent. */
        return { tabId: tab.id, items: self.agentSessions.get(tab.id)?.items() ?? [] };
      }),
    );
    return search(query, conversations);
  };

  const checkSignIn = async (): Promise<void> => {
    const claude = await deps.claude();
    const next =
      claude === undefined
        ? { ...unknownSignIn, verdict: { kind: "refused" as const, reason: "Claude Code (claude) was not found" } }
        : await readAuthStatus(claude, deps.env, deps.paths.home).then((ran) =>
            judgeSignIn(ran.stdout, deps.now(), ran.ok ? undefined : ran.failure, deps.ownToken),
          );
    self.signIn = next;
    self.plan = next.plan ?? self.plan;
    deps.log(
      `sign-in: ${next.verdict.kind === "admitted" ? "admitted" : `refused (${next.verdict.reason})`}${next.expiresAt === undefined ? "" : `, expires ${next.expiresAt.toISOString()}`}`,
    );
    publishStatus();
  };

  const sessionOrThrow = (tabId: string): Session => {
    const session = self.sessions.get(tabId) ?? self.agentSessions.get(tabId);
    if (session === undefined) {
      throw new RefusedError(layout.findTab(self.stored.workspace, tabId) === undefined ? "notFound" : "invalid", "Not a Claude tab");
    }
    return session;
  };

  const terminalOrThrow = (tabId: string): HeldTerminal => {
    const terminal = self.terminals.get(tabId);
    if (terminal === undefined) {
      throw new RefusedError(layout.findTab(self.stored.workspace, tabId) === undefined ? "notFound" : "failedPrecondition", "No shell is running in that tab");
    }
    return terminal;
  };

  const sessionName = async (sessionId: string, folder: string): Promise<SDKSessionInfo> => {
    const info = await deps.sdk.getSessionInfo(sessionId, { dir: folder });
    if (info === undefined) {
      throw new RefusedError("notFound", "No such session in this folder");
    }
    return info;
  };

  const start = (): void => {
    const referenced = new Set([
      ...[...self.stored.drafts.values()].flatMap((draft) => draft.images.map((image) => image.file)),
      ...[...self.stored.queues.values()].flatMap((queue) => queue.flatMap((message) => message.images.map((image) => image.file))),
      ...deps.store.conversations.images(),
    ]);
    deps.images.keepOnly(referenced);
    for (const project of self.stored.workspace.projects) {
      for (const tab of project.tabs) {
        startSession(tab, project);
        startAgentSession(tab, project);
        startTerminal(tab, project, undefined);
      }
    }
    background(() => deps.shells.keepOnly((tabId) => layout.findTab(self.stored.workspace, tabId) !== undefined))();
    background(() =>
      refreshAgents().finally(() => {
        firstRead.agents.resolve(true);
      }),
    )();
    setInterval(background(refreshAgents), agentsCheckMs).unref();
    setInterval(restIdle, restCheckMs).unref();
    background(async () => {
      await checkSignIn().finally(() => {
        firstRead.signIn.resolve(true);
      });
      await pollUsage();
    })();
    setInterval(background(checkSignIn), signInCheckMs).unref();
    setInterval(background(pollUsage), usagePollMs).unref();
    setInterval(() => {
      if (isStopped()) {
        background(pollUsage)();
      }
    }, stoppedPollMs).unref();
  };

  const shutdown = (): void => {
    if (self.stopping) {
      return;
    }
    self.stopping = true;
    for (const judge of self.judges.values()) {
      judge.close();
    }
    for (const tabId of [...self.sessions.keys(), ...self.agentSessions.keys(), ...self.terminals.keys()]) {
      self.sessions.get(tabId)?.close();
      self.agentSessions.get(tabId)?.close();
      self.terminals.get(tabId)?.detach();
    }
  };

  return {
    start,
    shutdown,
    updateReady,
    resumeInterrupted,
    searchConversations,
    sequence: () => deps.bus.sequence(),
    workspace: snapshot,
    status: () => statusSnapshot(self.usage, self.signIn, self.plan, deps.now()),
    session: sessionOrThrow,
    terminal: terminalOrThrow,
    agents: (): readonly KnownAgent[] => self.agents,
    /** A tab's models: Claude Code's list, then ids it does not list yet. */
    listModels: async (tabId: string): Promise<readonly ModelInfo[]> => {
      const listed = sessionOrThrow(tabId).models();
      return self.sessions.has(tabId)
        ? offeredModels(await claudeModels(listed), self.models, deps.claudeDefaults?.model ?? "claude-opus-5-6")
        : ((await listed) ?? []);
    },
    /** Sets a tab's model; an id typed in by hand is remembered for every tab. */
    setModel: async (tabId: string, model: string): Promise<void> => {
      await sessionOrThrow(tabId).setModel(model);
      if (self.sessions.has(tabId) && model !== "") {
        self.models = rememberModel(self.models, model);
        writeModels(join(deps.paths.home, "models.json"), self.models);
      }
    },

    addProject: async (folder: string): Promise<string> => {
      if (!isAbsolute(folder)) {
        throw new RefusedError("invalid", "The folder must be an absolute path");
      }
      const info = await stat(folder).catch(() => undefined);
      if (info?.isDirectory() !== true) {
        throw new RefusedError("invalid", "The folder does not exist");
      }
      const existing = self.stored.workspace.projects.find((project) => project.folder === folder);
      if (existing !== undefined) {
        apply(layout.showProject(self.stored.workspace, existing.id, randomUUID()));
        return existing.id;
      }
      const id = randomUUID();
      apply(layout.addProject(self.stored.workspace, { id, folder, name: basename(folder) === "" ? folder : basename(folder) }));
      return id;
    },
    renameProject: (projectId: string, name: string): void => {
      apply(layout.renameProject(self.stored.workspace, projectId, name));
    },
    reorderProjects: (ids: readonly string[]): void => {
      apply(layout.reorderProjects(self.stored.workspace, ids));
    },
    removeProject: (projectId: string): void => {
      const project = layout.findProject(self.stored.workspace, projectId);
      if (project === undefined) {
        throw new RefusedError("notFound", "No such project");
      }
      const tabIds = project.tabs.map((tab) => tab.id);
      for (const tabId of tabIds) {
        stopTab(tabId);
      }
      apply(layout.removeProject(self.stored.workspace, projectId), withoutTabs(tabIds));
      forgetGone();
    },
    showProject: (projectId: string): void => {
      apply(layout.showProject(self.stored.workspace, projectId, randomUUID()));
    },
    hideProject: (projectId: string): void => {
      apply(layout.hideProject(self.stored.workspace, projectId));
    },
    resize: (branchId: string, ratio: number): void => {
      apply(layout.resize(self.stored.workspace, branchId, ratio));
    },
    setSidebar: (sidebar: layout.Sidebar): void => {
      apply(layout.setSidebar(self.stored.workspace, sidebar));
    },
    foldProject: (projectId: string, folding: layout.Folding): void => {
      apply(layout.foldProject(self.stored.workspace, projectId, folding));
    },
    showNextNeedingYou: (): string => {
      const marks = new Map(layout.allTabs(self.stored.workspace).map((tab) => [tab.id, markOf(tab.id)] as const));
      const next = attention.longestWaiting(marks);
      if (next !== undefined) {
        apply(layout.focusTab(self.stored.workspace, next, randomUUID()));
      }
      return next ?? "";
    },
    reportView: (windowFocused: boolean, onScreen: readonly string[]): void => {
      /* Another machine's tab on this window is that machine's to report. */
      const shown = onScreen.filter((tabId) => !isRemote(tabId));
      self.view = { windowFocused, shown: new Set(shown) };
      for (const tabId of shown) {
        updateSignals(tabId, (signals) => attention.viewed(signals, self.view, tabId));
        self.sessions.get(tabId)?.ensureStarted();
        self.agentSessions.get(tabId)?.ensureStarted();
      }
    },
    markSeen: (tabIds: readonly string[]): void => {
      for (const tabId of tabIds) {
        updateSignals(tabId, attention.seen);
      }
    },

    openTab: async (projectId: string, what: OpenWhat, placement: layout.Placement, options: OpenOptions = {}): Promise<string> => {
      const project = layout.findProject(self.stored.workspace, projectId);
      if (project === undefined) {
        throw new RefusedError("notFound", "No such project");
      }
      const id = randomUUID();
      const tab = await (async (): Promise<layout.Tab> => {
        switch (what.kind) {
          case "newClaude": {
            return {
              id,
              name: "Claude",
              customName: undefined,
              binding: { kind: "claude", sessionId: undefined, model: undefined, effort: undefined, permissionMode: undefined, running: false },
            };
          }
          case "attachClaude": {
            const info = await sessionName(what.sessionId, project.folder);
            return {
              id,
              name: info.customTitle ?? info.summary,
              customName: undefined,
              binding: { kind: "claude", sessionId: what.sessionId, model: undefined, effort: undefined, permissionMode: undefined, running: false },
            };
          }
          case "newShell": {
            return {
              id,
              name: what.command ?? basename(deps.shell),
              customName: undefined,
              binding: { kind: "shell", command: what.command },
            };
          }
          case "newAgent": {
            await refreshAgents();
            const agent = agentOf(what.agentId);
            if (agent === undefined) {
              throw new RefusedError("notFound", "No such agent");
            }
            if (agent.path === undefined) {
              throw new RefusedError("failedPrecondition", `${agent.name} (${agent.command}) was not found on deskd's PATH`);
            }
            return {
              id,
              name: agent.name,
              customName: undefined,
              binding: {
                kind: "agent",
                agentId: agent.id,
                sessionId: undefined,
                model: undefined,
                effort: undefined,
                permissionMode: undefined,
                running: false,
              },
            };
          }
        }
      })();
      const labelled = withOptions(tab, options);
      apply(layout.openTab(self.stored.workspace, projectId, labelled, placement, randomUUID()));
      startSession(labelled, project);
      startAgentSession(labelled, project);
      startTerminal(labelled, project, what.kind === "newShell" ? what.command : undefined);
      const prompt = options.prompt ?? "";
      if (prompt !== "") {
        await sessionOrThrow(id).send(prompt, [], false);
      }
      return id;
    },
    setLabels: (tabId: string, labels: layout.Labels): void => {
      apply(layout.setLabels(self.stored.workspace, tabId, checkLabels(labels)));
    },
    closeTab: (tabId: string, confirmed: boolean): boolean => {
      tabOrThrow(tabId);
      if ((self.sessions.get(tabId) ?? self.agentSessions.get(tabId))?.isWorking() === true && !confirmed) {
        return true;
      }
      stopTab(tabId);
      apply(layout.closeTab(self.stored.workspace, tabId), withoutTabs([tabId]));
      forgetGone();
      return false;
    },
    renameTab: (tabId: string, name: string): void => {
      apply(layout.renameTab(self.stored.workspace, tabId, name));
    },
    reorderTabs: (projectId: string, ids: readonly string[]): void => {
      apply(layout.reorderTabs(self.stored.workspace, projectId, ids));
    },
    focusTab: (tabId: string): void => {
      apply(layout.focusTab(self.stored.workspace, tabId, randomUUID()));
    },
    splitInto: (tabId: string, target: string, edge: Edge): void => {
      apply(layout.splitInto(self.stored.workspace, tabId, target, edge, randomUUID()));
    },
    unsplit: (tabId: string): void => {
      apply(layout.unsplit(self.stored.workspace, tabId));
    },
    hideTab: (tabId: string): void => {
      apply(layout.hideTab(self.stored.workspace, tabId));
    },
    zoomTab: (tabId: string): void => {
      apply(layout.zoomTab(self.stored.workspace, tabId, randomUUID()));
    },

    saveFile: (pieces: AsyncIterable<Piece>): Promise<string> => receiveFile(deps.paths.files, pieces),
    savePaste: async (text: string): Promise<string> => {
      await mkdir(deps.paths.pastes, { recursive: true, mode: 0o700 });
      const file = join(deps.paths.pastes, `${deps.now().toISOString().replaceAll(":", "-")}-${randomUUID().slice(0, 8)}.txt`);
      await writeFile(file, text, { mode: 0o600 });
      return file;
    },
    listSessions: (projectId: string): Promise<readonly SDKSessionInfo[]> => {
      const project = layout.findProject(self.stored.workspace, projectId);
      if (project === undefined) {
        throw new RefusedError("notFound", "No such project");
      }
      return deps.sdk.listSessions({ dir: project.folder });
    },
  };
};
