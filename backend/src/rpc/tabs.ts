import type { ServiceImpl } from "@connectrpc/connect";
import type { Desk, OpenWhat } from "../desk.ts";
import type { OpenRequest, Tabs } from "../gen/desk/v1/tabs_pb.js";
import type { Placement } from "../layout/workspace.ts";
import { RefusedError } from "../refused.ts";
import { edgeOf } from "./convert.ts";

const whatOf = (what: OpenRequest["what"]): OpenWhat => {
  switch (what.case) {
    case "newClaude": {
      return { kind: "newClaude" };
    }
    case "attachClaude": {
      return { kind: "attachClaude", sessionId: what.value.sessionId };
    }
    case "newShell": {
      return { kind: "newShell", command: what.value.command === "" ? undefined : what.value.command };
    }
    case "newAgent": {
      return { kind: "newAgent", agentId: what.value.agentId };
    }
    case undefined: {
      throw new RefusedError("invalid", "Say what the tab opens");
    }
  }
};

const placementOf = (placement: OpenRequest["placement"]): Placement => {
  const where = placement?.where;
  switch (where?.case) {
    case "beside": {
      return { kind: "beside", target: where.value.tabId, edge: edgeOf(where.value.edge) };
    }
    case "offscreen": {
      return { kind: "offscreen" };
    }
    case "alone":
    case undefined: {
      return { kind: "alone" };
    }
  }
};

export const tabsService = (desk: Desk): ServiceImpl<typeof Tabs> => ({
  open: async (request) => ({
    tabId: await desk.openTab(request.projectId, whatOf(request.what), placementOf(request.placement), {
      labels: request.labels,
      instructions: request.instructions,
      model: request.model,
      permissionMode: request.permissionMode,
      effort: request.effort,
      cwd: request.cwd,
      prompt: request.prompt,
    }),
  }),
  setLabels: (request) => {
    desk.setLabels(request.tabId, request.labels);
    return {};
  },
  close: (request) => ({ needsConfirmation: desk.closeTab(request.tabId, request.duringTurnConfirmed) }),
  rename: (request) => {
    desk.renameTab(request.tabId, request.name);
    return {};
  },
  reorder: (request) => {
    desk.reorderTabs(request.projectId, request.tabIds);
    return {};
  },
  focus: (request) => {
    desk.focusTab(request.tabId);
    return {};
  },
  splitInto: (request) => {
    desk.splitInto(request.tabId, request.targetTabId, edgeOf(request.edge));
    return {};
  },
  unsplit: (request) => {
    desk.unsplit(request.tabId);
    return {};
  },
  hide: (request) => {
    desk.hideTab(request.tabId);
    return {};
  },
  zoom: (request) => {
    desk.zoomTab(request.tabId);
    return {};
  },
});
