import "dart:async";

import "package:desk/app/press.dart";
import "package:desk/app/tone.dart";
import "package:desk/claude/model/labels.dart";
import "package:desk/claude/store/actions.dart";
import "package:desk/claude/widget/mcp_menu.dart";
import "package:desk/claude/widget/settings_menu.dart";
import "package:desk/claude/widget/tab_watch.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/gen/desk/v1/layout.pbenum.dart";
import "package:desk/gen/desk/v1/tabs.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/keyboard/model/command.dart";
import "package:desk/workspace/store/tab_actions.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:desk/workspace/widget/marks.dart";
import "package:desk/workspace/widget/pane_actions.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart" hide Tab;

class ClaudeHeader extends SteadyWatch {
  const ClaudeHeader({
    required this.project,
    required this.entry,
    required super.tab,
    super.key,
  });

  final Project project;
  final Tab entry;

  // A tab's header now carries its project's name too, so the chips compact,
  // then go, early enough that the title keeps room to be read.
  static const compactBelow = 820.0;
  static const tightBelow = 600.0;

  @override
  Widget show(BuildContext context, ClaudeTabState? state) {
    final tab = entry;
    final refused = state != null && state.failure.isNotEmpty;
    final known = context.state(models)[tab.id] ?? const IListConst([]);
    final percent = state?.contextPercent;
    return SizedBox(
      height: 36,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: LayoutBuilder(
          builder: (context, constraints) => Row(
            spacing: 8,
            children: [
              KindMark(
                kind: tab.kind,
                spinning: !refused && tab.activity == Activity.ACTIVITY_WORKING,
                color: refused
                    ? Tone.red.color
                    : (tab.attention == Attention.ATTENTION_NEEDS_YOU
                          ? Tone.amber.color
                          : Tone.accent.color),
              ),
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: TabTitle(project: project, tab: tab),
                ),
              ),
              if (tab.kind == TabKind.TAB_KIND_AGENT &&
                  tab.agentName != tab.name)
                Text(
                  tab.agentName,
                  maxLines: 1,
                  style: TextStyle(fontSize: 12, color: Tone.quiet.color),
                ),
              if (tab.kind == TabKind.TAB_KIND_AGENT &&
                  (state?.signIn.isNotEmpty ?? false) &&
                  constraints.maxWidth >= tightBelow)
                _AgentSignIn(project: project, tab: tab),
              if (state != null && state.model.isNotEmpty)
                SettingsMenu(
                  tab: tab.id,
                  state: state,
                  models: known,
                  compact: constraints.maxWidth < compactBelow,
                  modes: tab.kind != TabKind.TAB_KIND_AGENT
                      ? Mode.values
                      : state.permissionMode == Mode.bypass.value
                      ? const []
                      : Mode.agents,
                  onSignIn:
                      tab.kind == TabKind.TAB_KIND_AGENT &&
                          _signInOf(context, tab).isNotEmpty
                      ? () => _openSignIn(context, project, tab)
                      : null,
                ),
              if ((state?.weekShare ?? 0) > 0 &&
                  constraints.maxWidth >= compactBelow)
                _WeekShare(share: state?.weekShare ?? 0),
              if (percent != null && constraints.maxWidth >= tightBelow)
                _Meter(
                  percent: percent,
                  compact: constraints.maxWidth < compactBelow,
                ),
              if (state != null &&
                  state.mcpServers.isNotEmpty &&
                  constraints.maxWidth >= tightBelow)
                McpMenu(project: project, tab: tab.id, state: state),
              _State(
                tab: tab.id,
                state: state,
                compact: constraints.maxWidth < compactBelow,
              ),
              PaneActions(project: project, tab: tab.id),
            ],
          ),
        ),
      ),
    );
  }
}

/// The agent's own sign-in command (OpenCode's providers and keys), empty
/// when it has none.
String _signInOf(BuildContext context, Tab tab) =>
    context
        .state(workspace)
        .agents
        .where((agent) => agent.id == tab.agentId)
        .firstOrNull
        ?.signIn ??
    "";

/// Opens the agent's sign-in in a shell tab below the agent tab, so a key
/// goes from the owner to the agent and never through desk.
void _openSignIn(BuildContext context, Project project, Tab tab) {
  final command = _signInOf(context, tab);
  if (command.isEmpty) {
    return;
  }
  unawaited(
    context.fire(
      tabOpened,
      OpenRequest(
        projectId: project.id,
        newShell: NewShell(command: command),
        placement: Placement(
          beside: Beside(tabId: tab.id, edge: Edge.EDGE_BELOW),
        ),
      ),
    ),
  );
}

/// Shown only once the agent has said it needs a sign-in: desk cannot see
/// which providers an agent holds keys for. Otherwise the sign-in is the
/// last entry of the model menu.
class _AgentSignIn extends StatelessWidget {
  const _AgentSignIn({required this.project, required this.tab});

  final Project project;
  final Tab tab;

  @override
  Widget build(BuildContext context) => _signInOf(context, tab).isEmpty
      ? const SizedBox.shrink()
      : HeaderButton(
          label: "Sign in",
          onTap: () => _openSignIn(context, project, tab),
        );
}

class HeaderButton extends StatelessWidget {
  const HeaderButton({required this.label, required this.onTap, super.key});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Press(
    onTap: onTap,
    decoration: BoxDecoration(
      color: Tone.field.color,
      borderRadius: BorderRadius.circular(6),
    ),
    child: Container(
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Center(
        widthFactor: 1,
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 11.5, color: Tone.muted.color),
        ),
      ),
    ),
  );
}

class _Meter extends StatelessWidget {
  const _Meter({required this.percent, required this.compact});

  final int percent;
  final bool compact;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: "Context $percent% full",
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 5,
      children: [
        if (!compact)
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: SizedBox(
              width: 34,
              height: 4,
              child: LinearProgressIndicator(
                value: (percent / 100).clamp(0, 1),
                backgroundColor: Tone.rule.color,
                color: Tone.muted.color,
              ),
            ),
          ),
        Text(
          "$percent%",
          style: TextStyle(fontSize: 11.5, color: Tone.quiet.color),
        ),
      ],
    ),
  );
}

/// How much of the weekly limit this tab has used this week.
class _WeekShare extends StatelessWidget {
  const _WeekShare({required this.share});

  final double share;

  @override
  Widget build(BuildContext context) {
    final percent = share * 100;
    final shown = percent < 1 ? "<1%" : "${percent.round()}%";
    return Tooltip(
      message: "This tab has used about $shown of the weekly limit this week",
      child: Text(
        "week $shown",
        style: TextStyle(fontSize: 11.5, color: Tone.quiet.color),
      ),
    );
  }
}

class _State extends StatelessWidget {
  const _State({required this.tab, required this.state, required this.compact});

  final String tab;
  final ClaudeTabState? state;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (context.state(closingTab) == tab) {
      return Text(
        "${Command.closeTab.keys} again to close",
        style: TextStyle(fontSize: 12, color: Tone.muted.color),
      );
    }
    final state = this.state;
    final (label, color) = state != null && state.failure.isNotEmpty
        ? ("refused", Tone.red.color)
        : switch (state?.turn) {
            TurnState.TURN_STATE_WORKING => ("working", Tone.accent.color),
            TurnState.TURN_STATE_WAITING_FOR_YOU => (
              "needs you",
              Tone.amber.color,
            ),
            TurnState.TURN_STATE_FAILED => ("failed", Tone.red.color),
            TurnState.TURN_STATE_STARTING => ("starting", Tone.quiet.color),
            _ => ("idle", Tone.quiet.color),
          };
    return Tooltip(
      message: compact ? label : "",
      child: Text(
        compact ? "●" : "● $label",
        style: TextStyle(fontSize: 12, color: color),
      ),
    );
  }
}
