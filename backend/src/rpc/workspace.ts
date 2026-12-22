import type { ServiceImpl } from "@connectrpc/connect";
import type { Desk } from "../desk.ts";
import type { Workspace } from "../gen/desk/v1/workspace_pb.js";
import { foldingOf } from "./convert.ts";

export const workspaceService = (desk: Desk): ServiceImpl<typeof Workspace> => ({
  get: () => ({ workspace: desk.workspace(), sequence: desk.sequence() }),
  addProject: async (request) => ({ projectId: await desk.addProject(request.folder) }),
  renameProject: (request) => {
    desk.renameProject(request.projectId, request.name);
    return {};
  },
  reorderProjects: (request) => {
    desk.reorderProjects(request.projectIds);
    return {};
  },
  removeProject: (request) => {
    desk.removeProject(request.projectId);
    return {};
  },
  showProject: (request) => {
    desk.showProject(request.projectId);
    return {};
  },
  hideProject: (request) => {
    desk.hideProject(request.projectId);
    return {};
  },
  resize: (request) => {
    desk.resize(request.branchId, request.ratio);
    return {};
  },
  setSidebar: (request) => {
    const width = request.sidebar?.width ?? 0;
    desk.setSidebar({
      width: width > 0 ? width : undefined,
      collapsed: request.sidebar?.collapsed ?? false,
      foldedMachines: request.sidebar?.foldedMachines ?? [],
    });
    return {};
  },
  foldProject: (request) => {
    desk.foldProject(request.projectId, foldingOf(request.folding));
    return {};
  },
  showNextNeedingYou: () => ({ tabId: desk.showNextNeedingYou() }),
  markSeen: (request) => {
    desk.markSeen(request.tabIds);
    return {};
  },
  reportView: (request) => {
    desk.reportView(request.windowFocused, request.shownTabIds);
    return {};
  },
});
