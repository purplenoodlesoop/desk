import "dart:async";

import "package:desk/app/menu_entry.dart";
import "package:desk/app/tone.dart";
import "package:desk/claude/model/labels.dart";
import "package:desk/claude/store/actions.dart";
import "package:desk/claude/widget/header.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

class SettingsMenu extends StatelessWidget {
  const SettingsMenu({
    required this.tab,
    required this.state,
    required this.models,
    required this.compact,
    super.key,
  });

  final String tab;
  final ClaudeTabState state;
  final IList<Model> models;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final current = models.where((m) => m.value == state.model).firstOrNull;
    return MenuAnchor(
      menuChildren: [
        for (final model in models)
          _Choice(
            label: model.displayName.isEmpty ? model.value : model.displayName,
            chosen: model.value == state.model,
            onPressed: () => unawaited(
              context.fire(
                modelSet,
                SetModelRequest(tabId: tab, model: model.value),
              ),
            ),
          ),
        for (final effort in current?.efforts ?? const <String>[])
          _Choice(
            label: effort,
            chosen: effort == state.effort,
            onPressed: () => unawaited(
              context.fire(
                effortSet,
                SetEffortRequest(tabId: tab, effort: effort),
              ),
            ),
          ),
        for (final mode
            in state.permissionMode.isEmpty ? const <Mode>[] : Mode.values)
          _Choice(
            label: mode.label,
            chosen: mode.value == state.permissionMode,
            onPressed: () => unawaited(
              context.fire(
                modeSet,
                SetPermissionModeRequest(tabId: tab, mode: mode.value),
              ),
            ),
          ),
      ],
      builder: (context, menu, _) => HeaderButton(
        label: compact ? state.modelLabel(models) : state.settingsLabel(models),
        onTap: () {
          if (models.isEmpty) {
            unawaited(context.fire(modelsWanted, tab));
          }
          if (menu.isOpen) {
            menu.close();
          } else {
            menu.open();
          }
        },
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.chosen,
    required this.onPressed,
  });

  final String label;
  final bool chosen;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => MenuEntry(
    onPressed: onPressed,
    child: Text(
      label,
      style: TextStyle(color: chosen ? Tone.accent.color : Tone.text.color),
    ),
  );
}
