import type { ServiceImpl } from "@connectrpc/connect";
import type { Desk } from "../desk.ts";
import type { Status } from "../gen/desk/v1/status_pb.js";

export const statusService = (desk: Desk): ServiceImpl<typeof Status> => ({
  getStatus: () => ({ status: desk.status(), sequence: desk.sequence() }),
});
