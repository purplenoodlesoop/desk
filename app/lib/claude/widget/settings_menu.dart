import "dart:async";

import "package:desk/app/menu_entry.dart";
import "package:desk/app/tone.dart";
import "package:desk/claude/model/labels.dart";
import "package:desk/claude/store/actions.dart";
import "package:desk/claude/widget/header.dart";
import "package:desk/claude/widget/model_id_sheet.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

/// The tab's model, effort and mode, side by side in one popup: the model
/// on the left, the efforts that model offers next to it, the mode on the
/// right. Choosing one keeps the popup open, so all three can be set in one
/// go; it closes on a click outside or Escape.
class SettingsMenu extends StatelessWidget {
  const SettingsMenu({
    required this.tab,
    required this.state,
    required this.models,
    required this.compact,
    this.modes = Mode.values,
    this.onSignIn,
    super.key,
  });

  final String tab;
  final ClaudeTabState state;
  final IList<Model> models;
  final bool compact;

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
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          spacing: 4,
          children: [
            _Column(
              title: "Model",
              children: [
                for (final model in models)
                  _Choice(
                    label: model.displayName.isEmpty
                        ? model.value
                        : model.displayName,
                    chosen: model == current,
                    onPressed: () => unawaited(
                      context.fire(
                        modelSet,
                        SetModelRequest(tabId: tab, model: model.value),
                      ),
                    ),
                  ),
                MenuEntry(
                  onPressed: () => unawaited(() async {
                    final id = await askModelId(context);
                    if (id != null && context.mounted) {
                      await context.fire(
                        modelSet,
                        SetModelRequest(tabId: tab, model: id),
                      );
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
              _Column(
                title: "Effort",
                children: [
                  for (final effort in efforts)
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
                ],
              ),
            if (state.permissionMode.isNotEmpty && modes.isNotEmpty)
              _Column(
                title: "Mode",
                children: [
                  for (final mode in modes)
                    _Choice(
                      label: mode.label,
                      chosen: mode.value == state.permissionMode,
                      onPressed: () => unawaited(
                        context.fire(
                          modeSet,
                          SetPermissionModeRequest(
                            tabId: tab,
                            mode: mode.value,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ],
      builder: (context, menu, _) => HeaderButton(
        label: compact ? state.modelLabel(models) : state.settingsLabel(models),
        onTap: () {
          if (menu.isOpen) {
            menu.close();
          } else {
            // What a tab offers changes under a running app: a newer deskd, an
            // agent's update, another model.
            unawaited(context.fire(modelsWanted, tab));
            menu.open();
          }
        },
      ),
    );
  }
}

class _Column extends StatelessWidget {
  const _Column({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => IntrinsicWidth(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(9, 4, 9, 4),
          child: Text(
            title,
            style: TextStyle(fontSize: 11, color: Tone.faint.color),
          ),
        ),
        ...children,
      ],
    ),
  );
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
    closeOnActivate: false,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 7,
      children: [
        Container(
          width: 5,
          height: 5,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: chosen ? Tone.accent.color : Colors.transparent,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: chosen ? Tone.text.color : Tone.soft.color,
            fontWeight: chosen ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ],
    ),
  );
}
