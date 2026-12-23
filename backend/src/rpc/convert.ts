import { create } from "@bufbuild/protobuf";
import { timestampFromDate } from "@bufbuild/protobuf/wkt";
import { Axis, BranchSchema, Edge as ProtoEdge, SplitSchema, type Split } from "../gen/desk/v1/layout_pb.js";
import {
  LimitStatus,
  SignInSchema,
  StatusSnapshotSchema,
  UsageSchema,
  UsageWindowSchema,
  type StatusSnapshot,
} from "../gen/desk/v1/status_pb.js";
import {
  Activity,
  AgentSchema,
  Attention,
  Folding as ProtoFolding,
  ProjectSchema,
  SidebarSchema,
  TabKind,
  TabSchema,
  WindowLayoutSchema,
  type WorkspaceSnapshot,
  WorkspaceSnapshotSchema,
} from "../gen/desk/v1/workspace_pb.js";
import { TurnState } from "../gen/desk/v1/claude_pb.js";
import type { SignIn } from "../gate/sign-in.ts";
import type { Edge, Tree } from "../layout/tree.ts";
import { strongest, type Mark } from "../attention.ts";
import type { Binding, Folding, Tab, Workspace } from "../layout/workspace.ts";
import type { KnownAgent } from "../agent/registry.ts";
import { RefusedError } from "../refused.ts";
import { sendsStopped, type LimitLevel, type Usage } from "../status/usage.ts";

export const splitOf = (tree: Tree): Split =>
  tree.kind === "leaf"
    ? create(SplitSchema, { node: { case: "leaf", value: tree.leaf } })
    : create(SplitSchema, {
        node: {
          case: "branch",
          value: create(BranchSchema, {
            id: tree.id,
            axis: tree.axis === "row" ? Axis.ROW : Axis.COLUMN,
            ratio: tree.ratio,
            first: splitOf(tree.first),
            second: splitOf(tree.second),
          }),
        },
      });

const edges: ReadonlyMap<ProtoEdge, Edge> = new Map([
  [ProtoEdge.UNSPECIFIED, "right"],
  [ProtoEdge.RIGHT, "right"],
  [ProtoEdge.BELOW, "below"],
  [ProtoEdge.LEFT, "left"],
  [ProtoEdge.ABOVE, "above"],
]);

export const edgeOf = (edge: ProtoEdge): Edge => {
  const known = edges.get(edge);
  if (known === undefined) {
    throw new RefusedError("invalid", "Unknown edge");
  }
  return known;
};

const foldings: ReadonlyMap<ProtoFolding, Folding> = new Map([
  [ProtoFolding.UNSPECIFIED, "auto"],
  [ProtoFolding.AUTO, "auto"],
  [ProtoFolding.OPEN, "open"],
  [ProtoFolding.CLOSED, "closed"],
]);

export const foldingOf = (folding: ProtoFolding): Folding => {
  const known = foldings.get(folding);
  if (known === undefined) {
    throw new RefusedError("invalid", "Unknown folding");
  }
  return known;
};

const protoFolding = (folding: Folding): ProtoFolding => {
  switch (folding) {
    case "auto": {
      return ProtoFolding.AUTO;
    }
    case "open": {
      return ProtoFolding.OPEN;
    }
    case "closed": {
      return ProtoFolding.CLOSED;
    }
  }
};

const attentionOf = (mark: Mark): Attention => {
  switch (mark.kind) {
    case "none": {
      return Attention.NONE;
    }
    case "needsYou": {
      return Attention.NEEDS_YOU;
    }
    case "unseen": {
      return Attention.UNSEEN;
    }
  }
};

/** A tab's name: the owner's own, else "#ticket · role" from its labels, else its automatic name. */
export const displayName = (tab: Tab): string => {
  const ticket = tab.labels?.["ticket"];
  const role = tab.labels?.["role"];
  const labelled = ticket === undefined || role === undefined ? undefined : `#${ticket.replace(/^#/u, "")} · ${role}`;
  return tab.customName ?? labelled ?? tab.name;
};

export const activityOfTurn = (turn: TurnState, backgroundRunning: boolean): Activity => {
  switch (turn) {
    case TurnState.WORKING: {
      return Activity.WORKING;
    }
    case TurnState.WAITING_FOR_YOU: {
      return Activity.WAITING;
    }
    case TurnState.UNSPECIFIED:
    case TurnState.IDLE:
    case TurnState.FAILED:
    case TurnState.STARTING: {
      return backgroundRunning ? Activity.WORKING : Activity.IDLE;
    }
  }
};

const kindOf = (binding: Binding): TabKind => {
  switch (binding.kind) {
    case "claude": {
      return TabKind.CLAUDE;
    }
    case "shell": {
      return TabKind.SHELL;
    }
    case "agent": {
      return TabKind.AGENT;
    }
  }
};

const agentFields = (binding: Binding, agents: readonly KnownAgent[]): { readonly agentId?: string; readonly agentName?: string } => {
  if (binding.kind !== "agent") {
    return {};
  }
  const { agentId } = binding;
  return { agentId, agentName: agents.find((agent) => agent.id === agentId)?.name ?? agentId };
};

const sessionOf = (binding: Binding): string => (binding.kind === "shell" ? "" : (binding.sessionId ?? ""));

export const workspaceSnapshot = (
  workspace: Workspace,
  markOf: (tabId: string) => Mark,
  activityOf: (tabId: string) => Activity,
  agents: readonly KnownAgent[],
  keptOf: (tabId: string) => boolean = () => false,
): WorkspaceSnapshot =>
  create(WorkspaceSnapshotSchema, {
    projects: workspace.projects.map((project) => {
      /* A tab labelled hidden (a finished ticket's session) is not listed, so
         it adds nothing to the project's marks and counts. */
      const listed = project.tabs.filter((tab) => (tab.labels?.["hidden"] ?? "") === "");
      const marks = listed.map((tab) => markOf(tab.id));
      const activities = listed.map((tab) => activityOf(tab.id));
      return create(ProjectSchema, {
        id: project.id,
        folder: project.folder,
        name: project.name,
        tabs: project.tabs.map((tab) => {
          const mark = markOf(tab.id);
          return create(TabSchema, {
            id: tab.id,
            projectId: project.id,
            name: displayName(tab),
            kind: kindOf(tab.binding),
            attention: attentionOf(mark),
            ...(mark.kind === "none" ? {} : { attentionSince: timestampFromDate(mark.since) }),
            sessionId: sessionOf(tab.binding),
            activity: activityOf(tab.id),
            ...agentFields(tab.binding, agents),
            labels: { ...tab.labels },
            kept: keptOf(tab.id),
          });
        }),
        focusedTab: project.focusedTab ?? "",
        attention: attentionOf(strongest(marks)),
        working: activities.filter((activity) => activity === Activity.WORKING).length,
        waiting: activities.filter((activity) => activity === Activity.WAITING).length,
        folding: protoFolding(project.folding),
      });
    }),
    window: create(WindowLayoutSchema, {
      ...(workspace.window.root === undefined ? {} : { root: splitOf(workspace.window.root) }),
      focusedTab: workspace.window.focused ?? "",
      zoomedTab: workspace.window.zoomed ?? "",
    }),
    sidebar: create(SidebarSchema, {
      width: workspace.sidebar.width ?? 0,
      collapsed: workspace.sidebar.collapsed,
      foldedMachines: [...workspace.sidebar.foldedMachines],
    }),
    agents: agents.map((agent) =>
      create(AgentSchema, { id: agent.id, name: agent.name, available: agent.path !== undefined, signIn: agent.signIn }),
    ),
  });

const limitStatusOf = (level: LimitLevel): LimitStatus => {
  switch (level) {
    case "allowed": {
      return LimitStatus.ALLOWED;
    }
    case "warning": {
      return LimitStatus.WARNING;
    }
    case "reached": {
      return LimitStatus.REACHED;
    }
  }
};

const stoppedUntil = (usage: Usage, now: Date): Date | undefined => {
  const stop = sendsStopped(usage, now);
  switch (stop.kind) {
    case "none": {
      return undefined;
    }
    case "until": {
      return stop.until;
    }
    case "unknownEnd": {
      return [...usage.windows.values()]
        .flatMap((window) => (window.resetsAt === undefined ? [] : [window.resetsAt]))
        .toSorted((a, b) => b.getTime() - a.getTime())
        .at(0);
    }
  }
};

export const statusSnapshot = (usage: Usage, signIn: SignIn, plan: string | undefined, now: Date): StatusSnapshot => {
  const until = stoppedUntil(usage, now);
  return create(StatusSnapshotSchema, {
    usage: create(UsageSchema, {
      windows: [...usage.windows.values()].map((window) =>
        create(UsageWindowSchema, {
          kind: window.kind,
          label: window.label,
          utilization: window.utilization,
          ...(window.resetsAt === undefined ? {} : { resetsAt: timestampFromDate(window.resetsAt) }),
          status: limitStatusOf(window.level),
        }),
      ),
      ...(until === undefined ? {} : { sendsStoppedUntil: timestampFromDate(until) }),
      known: usage.windows.size > 0,
      plan: plan ?? signIn.plan ?? "",
    }),
    signIn: create(SignInSchema, {
      admitted: signIn.verdict.kind === "admitted",
      reason: signIn.verdict.kind === "refused" ? signIn.verdict.reason : "",
      ...(signIn.expiresAt === undefined ? {} : { expiresAt: timestampFromDate(signIn.expiresAt) }),
      expiringSoon: signIn.expiringSoon,
    }),
  });
};
