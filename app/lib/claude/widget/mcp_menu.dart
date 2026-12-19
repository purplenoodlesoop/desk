import "dart:async";

import "package:desk/app/hover.dart";
import "package:desk/app/press.dart";
import "package:desk/app/tone.dart";
import "package:desk/claude/model/labels.dart";
import "package:desk/claude/store/actions.dart";
import "package:desk/claude/widget/header.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/gen/desk/v1/tabs.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/workspace/store/tab_actions.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

/// The tab's MCP servers, one row each: a status dot, the server's short
/// name, where it comes from, and its status; a row's actions show while the
/// pointer is on it.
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
      IntrinsicWidth(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final server in state.mcpServers)
              _Server(project: project, tab: tab, server: server),
          ],
        ),
      ),
    ],
    builder: (context, menu, _) => HeaderButton(
      label: "MCP ${state.connectedServers}",
      onTap: () => menu.isOpen ? menu.close() : menu.open(),
    ),
  );
}

/// A server's name as Claude Code reports it, split into the name to show
/// and where it comes from: `plugin:github:github` is github from a plugin,
/// `claude.ai Gmail` is Gmail from claude.ai.
(String, String) mcpName(String name) {
  if (name.startsWith("plugin:")) {
    final parts = name.substring("plugin:".length).split(":");
    final last = parts.last;
    return (
      parts.length > 1 && parts.first != last ? "${parts.first} $last" : last,
      "plugin",
    );
  }
  if (name.startsWith("claude.ai ")) {
    return (name.substring("claude.ai ".length), "claude.ai");
  }
  return (name, "");
}

class _Server extends StatelessWidget {
  const _Server({
    required this.project,
    required this.tab,
    required this.server,
  });

  final Project project;
  final String tab;
  final McpServer server;

  Color get _dot => switch (server.status) {
    McpStatus.MCP_STATUS_CONNECTED => Tone.added.color,
    McpStatus.MCP_STATUS_NEEDS_SIGN_IN => Tone.amber.color,
    McpStatus.MCP_STATUS_FAILED => Tone.red.color,
    _ => Tone.faint.color,
  };

  @override
  Widget build(BuildContext context) {
    final (name, source) = mcpName(server.name);
    final off = server.status == McpStatus.MCP_STATUS_DISABLED;
    return Tooltip(
      message: server.error,
      child: Hover(
        builder: (context, hovered) => Container(
          height: 30,
          padding: const EdgeInsets.symmetric(horizontal: 9),
          decoration: BoxDecoration(
            color: hovered ? Tone.edge.color : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            spacing: 8,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(shape: BoxShape.circle, color: _dot),
              ),
              Text(
                name,
                style: TextStyle(
                  fontSize: 13,
                  color: off ? Tone.quiet.color : Tone.text.color,
                ),
              ),
              if (source.isNotEmpty)
                Text(
                  source,
                  style: TextStyle(fontSize: 11.5, color: Tone.faint.color),
                ),
              const Spacer(),
              const SizedBox(width: 16),
              // Both are laid out, so the row keeps its width either way.
              IndexedStack(
                index: hovered ? 1 : 0,
                alignment: AlignmentDirectional.centerEnd,
                children: [
                  Text(
                    server.status.label,
                    style: TextStyle(fontSize: 12, color: Tone.quiet.color),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 4,
                    children: [
                      if (server.status == McpStatus.MCP_STATUS_NEEDS_SIGN_IN)
                        _Action(
                          label: "Sign in",
                          onTap: () => unawaited(
                            context.fire(
                              tabOpened,
                              OpenRequest(
                                projectId: project.id,
                                newShell: NewShell(command: "claude"),
                                placement: Placement(alone: Alone()),
                              ),
                            ),
                          ),
                        ),
                      if (!off)
                        _Action(
                          label: "Reconnect",
                          onTap: () => unawaited(
                            context.fire(
                              mcpReconnected,
                              ReconnectMcpRequest(
                                tabId: tab,
                                name: server.name,
                              ),
                            ),
                          ),
                        ),
                      _Action(
                        label: off ? "Turn on" : "Turn off",
                        onTap: () => unawaited(
                          context.fire(
                            mcpToggled,
                            ToggleMcpRequest(
                              tabId: tab,
                              name: server.name,
                              enabled: off,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Press(
    onTap: onTap,
    decoration: BoxDecoration(
      color: Tone.field.color,
      borderRadius: BorderRadius.circular(5),
    ),
    hovered: BoxDecoration(
      color: Tone.pill.color,
      borderRadius: BorderRadius.circular(5),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      child: Text(
        label,
        style: TextStyle(fontSize: 11.5, color: Tone.soft.color),
      ),
    ),
  );
}
