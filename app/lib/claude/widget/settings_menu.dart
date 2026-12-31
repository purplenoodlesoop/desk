import "dart:async";

import "package:desk/app/menu_button.dart";
import "package:desk/app/menu_entry.dart";
import "package:desk/app/tone.dart";
import "package:desk/claude/model/labels.dart";
import "package:desk/claude/store/actions.dart";
import "package:desk/claude/store/endings.dart";
import "package:desk/claude/widget/agent_column.dart";
import "package:desk/claude/widget/header.dart";
import "package:desk/claude/widget/menu_column.dart";
import "package:desk/claude/widget/model_id_sheet.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/keyboard/model/aim.dart";
import "package:desk/keyboard/model/command.dart";
import "package:desk/keyboard/widget/command_entry.dart";
import "package:desk/workspace/model/agents.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart" hide Tab;

/// Who has the tab's conversation, with which model, effort and mode, side by
/// side in one popup, or below each other where it is too narrow. Choosing one
/// keeps the popup open, so all can be set in one go; it closes on a click
/// outside or Escape. Once another agent is to go on, all is about that one.
/// The conversation is forked from here too.
class SettingsMenu extends StatelessWidget {
  const SettingsMenu({
    required this.tab,
    required this.state,
    required this.models,
    required this.compact,
    this.agents = const IListConst([]),
    this.onSignIn,
    super.key,
  });

  final Tab tab;
  final ClaudeTabState state;

  /// Null for as long as the agent has not told them: a model has no name to be
  /// read by until then.
  final IList<Model>? models;
  final bool compact;

  /// Who could go on with the conversation: a choice from two on.
  final IList<Agent> agents;

  /// An agent tab's own sign-in, for adding a provider's key: the last entry
  /// under the models.
  final VoidCallback? onSignIn;

  @override
  Widget build(BuildContext context) {
    final models = this.models ?? const IListConst([]);
    final waits = state.nextAgent.isNotEmpty;
    final chosen = waits ? agents.named(state.nextAgent) : tab.agent;
    // One that waits takes the models that it told of, and none by its id.
    final told = waits && chosen.id != "claude";
    final ahead = state.ahead;
    final offered = waits ? state.nextSettings.models.toIList() : models;
    final current = ahead.currentModel(offered);
    final efforts = ahead.efforts(offered, usual: told);
    final modes = Mode.of(chosen.id, ahead.permissionMode);
    // Nothing else is to be chosen before that is answered, and the question
    // stands beside the choice it came from and not below a long list.
    final asked = context.state(endings).containsKey(tab.id);
    return MenuAnchor(
      menuChildren: [
        MenuColumns(
          children: [
            if (agents.length > 1)
              AgentColumn(tab: tab.id, agents: agents, chosen: chosen),
            if (!asked && (!waits || offered.isNotEmpty))
              MenuColumn(
                title: "Model",
                children: [
                  for (final model in offered)
                    MenuChoice(
                      label: model.displayName.isEmpty
                          ? model.value
                          : model.displayName,
                      chosen: model == current,
                      onPressed: () => context.fire(
                        modelSet,
                        SetModelRequest(tabId: tab.id, model: model.value),
                      ),
                    ),
                  if (!told)
                    MenuEntry(
                      onPressed: () => unawaited(() async {
                        final id = await askModelId(context);
                        if (id != null && context.mounted) {
                          await context
                              .fire(
                                modelSet,
                                SetModelRequest(tabId: tab.id, model: id),
                              )
                              .settled;
                        }
                      }()),
                      child: Text(
                        "Other model…",
                        style: TextStyle(color: Tone.muted.color),
                      ),
                    ),
                  if (onSignIn case final signIn? when !waits)
                    MenuEntry(
                      onPressed: signIn,
                      child: Text(
                        "Sign in…",
                        style: TextStyle(color: Tone.muted.color),
                      ),
                    ),
                ],
              ),
            if (!asked && efforts.isNotEmpty)
              MenuColumn(
                title: "Effort",
                children: [
                  for (final effort in efforts)
                    MenuChoice(
                      label: effort,
                      chosen: effort == ahead.effort,
                      onPressed: () => context.fire(
                        effortSet,
                        SetEffortRequest(tabId: tab.id, effort: effort),
                      ),
                    ),
                ],
              ),
            if (!asked && ahead.permissionMode.isNotEmpty && modes.isNotEmpty)
              MenuColumn(
                title: "Mode",
                children: [
                  for (final mode in modes)
                    MenuChoice(
                      label: mode.label,
                      chosen: mode.value == ahead.permissionMode,
                      onPressed: () => context.fire(
                        modeSet,
                        SetPermissionModeRequest(
                          tabId: tab.id,
                          mode: mode.value,
                        ),
                      ),
                    ),
                ],
              ),
          ],
        ),
        if (agents.length > 1)
          AgentNote(tab: tab, state: state, agents: agents, chosen: chosen),
        const MenuRule(),
        CommandEntry(command: Command.fork, aim: Aim.tab(tab.id)),
      ],
      builder: (context, menu, _) => HeaderButton(
        label: state.model.isEmpty || this.models == null
            ? tab.agent.name
            : compact
            ? state.modelLabel(models)
            : state.settingsLabel(models),
        onTap: () {
          if (menu.isOpen) {
            menu.close();
          } else {
            // What a tab offers changes under a running app: a newer deskd, an
            // agent's update, another model.
            context
              ..fire(modelsWanted, tab.id)
              ..fire(endingDropped, tab.id);
            menu.open();
          }
        },
      ),
    );
  }
}
