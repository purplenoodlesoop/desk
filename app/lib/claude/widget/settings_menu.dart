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
/// outside or Escape. The conversation is forked from here too.
class SettingsMenu extends StatelessWidget {
  const SettingsMenu({
    required this.tab,
    required this.state,
    required this.models,
    required this.compact,
    this.agents = const IListConst([]),
    this.modes = Mode.values,
    this.onSignIn,
    super.key,
  });

  final Tab tab;
  final ClaudeTabState state;
  final IList<Model> models;
  final bool compact;

  /// Who could go on with the conversation: a choice from two on.
  final IList<Agent> agents;

  /// The modes this tab can be put on: none for a program's agent.
  final List<Mode> modes;

  /// An agent tab's own sign-in, for adding a provider's key: the last entry
  /// under the models.
  final VoidCallback? onSignIn;

  @override
  Widget build(BuildContext context) {
    final current = state.currentModel(models);
    final efforts = current?.efforts ?? const <String>[];
    return MenuAnchor(
      menuChildren: [
        MenuColumns(
          children: [
            if (agents.length > 1)
              AgentColumn(tab: tab, state: state, agents: agents),
            MenuColumn(
              title: "Model",
              children: [
                for (final model in models)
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
                if (onSignIn case final signIn?)
                  MenuEntry(
                    onPressed: signIn,
                    child: Text(
                      "Sign in…",
                      style: TextStyle(color: Tone.muted.color),
                    ),
                  ),
              ],
            ),
            if (efforts.isNotEmpty)
              MenuColumn(
                title: "Effort",
                children: [
                  for (final effort in efforts)
                    MenuChoice(
                      label: effort,
                      chosen: effort == state.effort,
                      onPressed: () => context.fire(
                        effortSet,
                        SetEffortRequest(tabId: tab.id, effort: effort),
                      ),
                    ),
                ],
              ),
            if (state.permissionMode.isNotEmpty && modes.isNotEmpty)
              MenuColumn(
                title: "Mode",
                children: [
                  for (final mode in modes)
                    MenuChoice(
                      label: mode.label,
                      chosen: mode.value == state.permissionMode,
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
        const MenuRule(),
        CommandEntry(command: Command.fork, aim: Aim.tab(tab.id)),
      ],
      builder: (context, menu, _) => HeaderButton(
        label: state.model.isEmpty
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
