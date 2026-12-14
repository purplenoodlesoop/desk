import type { McpServerStatus } from "@anthropic-ai/claude-agent-sdk";
import { create } from "@bufbuild/protobuf";
import { McpServerSchema, McpStatus, type McpServer } from "../gen/desk/v1/claude_pb.js";

export const mcpStatusOf = (status: string): McpStatus => {
  switch (status) {
    case "connected": {
      return McpStatus.CONNECTED;
    }
    case "failed": {
      return McpStatus.FAILED;
    }
    case "needs-auth": {
      return McpStatus.NEEDS_SIGN_IN;
    }
    case "disabled": {
      return McpStatus.DISABLED;
    }
    case "pending": {
      return McpStatus.PENDING;
    }
    default: {
      return McpStatus.UNSPECIFIED;
    }
  }
};

export const mcpServersOf = (
  servers: readonly Pick<McpServerStatus, "name" | "status" | "error">[] | readonly { readonly name: string; readonly status: string }[],
): readonly McpServer[] =>
  servers.map((server) =>
    create(McpServerSchema, {
      name: server.name,
      status: mcpStatusOf(server.status),
      error: "error" in server && typeof server.error === "string" ? server.error : "",
    }),
  );
