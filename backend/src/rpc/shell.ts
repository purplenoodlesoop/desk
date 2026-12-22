import type { ServiceImpl } from "@connectrpc/connect";
import type { Desk } from "../desk.ts";
import type { Shell } from "../gen/desk/v1/shell_pb.js";

export const shellService = (desk: Desk): ServiceImpl<typeof Shell> => ({
  write: (request) => {
    desk.terminal(request.tabId).write(request.data);
    return {};
  },
  resizeTerminal: (request) => {
    desk.terminal(request.tabId).resize(request.columns, request.rows);
    return {};
  },
  read: async (request) => {
    const terminal = desk.terminal(request.tabId);
    await terminal.ready;
    const output = terminal.read();
    return { data: output.data, sequence: desk.sequence(), exited: output.exited, exitCode: output.exitCode };
  },
});
