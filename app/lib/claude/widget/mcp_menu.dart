import "dart:async";

import "package:desk/app/menu_entry.dart";
import "package:desk/claude/model/labels.dart";
import "package:desk/claude/store/actions.dart";
import "package:desk/claude/widget/header.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/gen/desk/v1/tabs.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/workspace/store/tab_actions.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

class McpMenu extends StatelessWidget {
  const McpMenu({
    required this.project,
    required this.tab,
    required this.state,
    super.key,
  });

  final Project project;
  final String tab;
  final ClaudeTabState state;

  @override
  Widget build(BuildContext context) => MenuAnchor(
    menuChildren: [
      for (final server in state.mcpServers)
        SubmenuButton(
          menuChildren: [
            if (server.status == McpStatus.MCP_STATUS_NEEDS_SIGN_IN)
              MenuEntry(
                onPressed: () => unawaited(
                  context.fire(
                    tabOpened,
                    OpenRequest(
                      projectId: project.id,
                      newShell: NewShell(command: "claude"),
                      placement: Placement(alone: Alone()),
                    ),
                  ),
                ),
                child: const Text("Sign in"),
              ),
            if (server.status != McpStatus.MCP_STATUS_DISABLED)
              MenuEntry(
                onPressed: () => unawaited(
                  context.fire(
                    mcpReconnected,
                    ReconnectMcpRequest(tabId: tab, name: server.name),
                  ),
                ),
                child: const Text("Reconnect"),
              ),
            MenuEntry(
              onPressed: () => unawaited(
                context.fire(
                  mcpToggled,
                  ToggleMcpRequest(
                    tabId: tab,
                    name: server.name,
                    enabled: server.status == McpStatus.MCP_STATUS_DISABLED,
                  ),
                ),
              ),
              child: Text(
                server.status == McpStatus.MCP_STATUS_DISABLED
                    ? "Turn on"
                    : "Turn off",
              ),
            ),
          ],
          child: Tooltip(
            message: server.error,
            child: Text("${server.name} · ${server.status.label}"),
          ),
        ),
    ],
    builder: (context, menu, _) => HeaderButton(
      label: "MCP ${state.connectedServers}",
      onTap: () => menu.isOpen ? menu.close() : menu.open(),
    ),
  );
}
