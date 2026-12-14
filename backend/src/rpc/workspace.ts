import type { ServiceImpl } from "@connectrpc/connect";
import type { Desk } from "../desk.ts";
import type { Workspace } from "../gen/desk/v1/workspace_pb.js";
import { edgeOf, foldingOf } from "./convert.ts";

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
  openCard: (request) => {
    desk.openCard(edgeOf(request.edge), {
      project: request.projectId === "" ? undefined : request.projectId,
      beside: request.besideProjectId === "" ? undefined : request.besideProjectId,
    });
    return {};
  },
  closeCard: (request) => {
    desk.closeCard(request.projectId);
    return {};
  },
  focusCard: (request) => {
    desk.focusCard(request.projectId);
    return {};
  },
  zoomCard: (request) => {
    desk.zoomCard(request.projectId);
    return {};
  },
  resize: (request) => {
    desk.resize(request.branchId, request.ratio);
    return {};
  },
  setSidebar: (request) => {
    const width = request.sidebar?.width ?? 0;
    desk.setSidebar({ width: width > 0 ? width : undefined, collapsed: request.sidebar?.collapsed ?? false });
    return {};
  },
  foldProject: (request) => {
    desk.foldProject(request.projectId, foldingOf(request.folding));
    return {};
  },
  showNextNeedingYou: () => ({ tabId: desk.showNextNeedingYou() }),
  reportView: (request) => {
    desk.reportView(request.windowFocused, request.shownTabIds);
    return {};
  },
});
