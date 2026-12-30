import "dart:async";

import "package:caffeine/caffeine.dart";
import "package:desk/app/glyph.dart";
import "package:desk/app/tone.dart";
import "package:desk/claude/model/composer.dart";
import "package:desk/claude/model/image_source.dart";
import "package:desk/claude/model/labels.dart";
import "package:desk/claude/store/actions.dart";
import "package:desk/claude/store/composers.dart";
import "package:desk/claude/store/composing.dart";
import "package:desk/claude/store/sending.dart";
import "package:desk/claude/widget/attachments.dart";
import "package:desk/claude/widget/composer_button.dart";
import "package:desk/claude/widget/queue_rows.dart";
import "package:desk/claude/widget/status_line.dart";
import "package:desk/claude/widget/suggestions.dart";
import "package:desk/claude/widget/tab_watch.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/keyboard/model/hint.dart";
import "package:desk/keyboard/model/key_hints.dart";
import "package:desk/link/store/calls.dart";
import "package:desk/workspace/model/agents.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:desktop_drop/desktop_drop.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter/services.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart" hide Tab;

class ComposerBox extends SteadyWatch {
  ComposerBox({required this.entry, super.key}) : super(tab: entry.id);

  final Tab entry;

  @override
  Widget show(BuildContext context, ClaudeTabState? state) {
    final composer = context.state(composers)[tab];
    if (composer == null) {
      return const SizedBox.shrink();
    }
    final queue = state?.queue ?? const <QueuedMessage>[];
    final steers = entry.kind != TabKind.TAB_KIND_AGENT;
    final next = state?.nextAgent ?? "";
    final to = next.isEmpty
        ? entry.agent
        : context
              .state(workspace)
              .agentsFor(entry)
              .firstWhere((agent) => agent.id == next);
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (queue.isNotEmpty)
            QueueRows(tab: tab, queue: queue, steers: steers),
          StatusLine(tab: tab),
          ValueListenableBuilder(
            valueListenable: composer.field,
            builder: (context, _, _) => Suggestions(
              tab: tab,
              composer: composer,
              commands: state?.slashCommands ?? const [],
            ),
          ),
          if (context.state(sending)[tab] case (:final name, :final part))
            Padding(
              padding: const EdgeInsets.only(left: 12, bottom: 6),
              child: Text(
                "Sending $name… ${(part * 100).floor()}%",
                style: TextStyle(fontSize: 12, color: Tone.muted.color),
              ),
            ),
          if (composer.images.isNotEmpty)
            Attachments(tab: tab, images: composer.images),
          _Field(
            tab: tab,
            composer: composer,
            during: state?.duringTurn ?? false,
            to: to.name,
            steers: steers,
            commands: state?.slashCommands ?? const [],
            suggestion: state?.suggestion ?? "",
          ),
        ],
      ),
    );
  }
}

/// Files dropped anywhere on a tab, transcript included, go to that tab's
/// composer, as if dropped on its field.
class ImageDrop extends StatelessWidget {
  const ImageDrop({required this.tab, required this.child, super.key});

  final String tab;
  final Widget child;

  @override
  Widget build(BuildContext context) => DropTarget(
    onDragDone: (details) => context.fire(dropped, (
      tab,
      details.files.map((file) => file.path).toIList(),
    )),
    child: child,
  );
}

class _Field extends StatelessWidget {
  const _Field({
    required this.tab,
    required this.composer,
    required this.during,
    required this.to,
    required this.steers,
    required this.commands,
    required this.suggestion,
  });

  final String tab;
  final Composer composer;
  final bool during;

  /// Who hears what is sent now.
  final String to;
  final bool steers;
  final List<String> commands;

  /// Claude Code's guess at the next prompt: shown in the empty field,
  /// taken with Tab, or with a button where there is no such key.
  final String suggestion;

  bool get _suggesting => suggestion.isNotEmpty && !during;

  void _take() => composer.field.value = TextEditingValue(
    text: suggestion,
    selection: TextSelection.collapsed(offset: suggestion.length),
  );

  KeyEventResult _key(BuildContext context, KeyEvent event) {
    if (event is KeyUpEvent) {
      return KeyEventResult.ignored;
    }
    final keys = HardwareKeyboard.instance;
    final key = event.logicalKey;
    // Control with Tab moves between the tabs on screen.
    if (key == LogicalKeyboardKey.tab && keys.isControlPressed) {
      return KeyEventResult.ignored;
    }
    final empty = composer.field.text.isEmpty;
    final matches = composer.slashMatches(commands);
    void fire<T>(Event<T> what, T value) => context.fire(what, value);
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      if (keys.isShiftPressed || keys.isMetaPressed) {
        return KeyEventResult.ignored;
      }
      fire(submitted, (tab, keys.isAltPressed));
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.keyV && keys.isMetaPressed) {
      fire(pasted, (tab, keys.isShiftPressed));
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.escape) {
      if (composer.editing != null) {
        fire(composerChanged, (tab, (Composer c) => c.cleared));
      } else if (during) {
        fire(interrupted, tab);
      }
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.tab && empty && _suggesting) {
      _take();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.tab && matches.isNotEmpty) {
      final pick = matches[composer.pick.clamp(0, matches.length - 1)];
      composer.field.value = TextEditingValue(
        text: "$pick ",
        selection: TextSelection.collapsed(offset: pick.length + 1),
      );
      return KeyEventResult.handled;
    }
    final arrow = key == LogicalKeyboardKey.arrowUp
        ? -1
        : (key == LogicalKeyboardKey.arrowDown ? 1 : 0);
    if (arrow != 0 && matches.isNotEmpty) {
      fire(composerChanged, (
        tab,
        (Composer c) =>
            c.copyWith(pick: (c.pick + arrow).clamp(0, matches.length - 1)),
      ));
      return KeyEventResult.handled;
    }
    if (arrow == -1 && (empty || composer.recalled != null)) {
      fire(recalled, (tab, 1));
      return KeyEventResult.handled;
    }
    if (arrow == 1 && composer.recalled != null) {
      fire(recalled, (tab, -1));
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    skipTraversal: true,
    onKeyEvent: (_, event) => _key(context, event),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: Tone.field.color,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: 4,
        children: [
          Expanded(
            child: TextField(
              controller: composer.field,
              focusNode: composer.focus,
              minLines: 1,
              maxLines: 10,
              style: TextStyle(
                fontSize: 12.5,
                color: Tone.text.color,
                height: 1.45,
              ),
              cursorColor: Tone.accent.color,
              decoration: InputDecoration.collapsed(
                hintText: switch ((during, steers)) {
                  _ when _suggesting && KeyHints.shown => "$suggestion  ⇥",
                  _ when _suggesting => suggestion,
                  (true, true) when KeyHints.shown =>
                    "Message $to · ↩ queue · ⌥↩ steer · Esc interrupts",
                  (true, false) when KeyHints.shown =>
                    "Message $to · ↩ queue · Esc interrupts",
                  _ => "Message $to",
                },
                hintStyle: TextStyle(fontSize: 12.5, color: Tone.quiet.color),
              ),
            ),
          ),
          if (_suggesting && !KeyHints.shown)
            ValueListenableBuilder(
              valueListenable: composer.field,
              builder: (context, value, _) => value.text.isEmpty
                  ? ComposerButton(
                      hint: const Hint.key("Use the suggestion", "⇥"),
                      glyph: Glyph.check,
                      onTap: _take,
                    )
                  : const SizedBox.shrink(),
            ),
          if (ImageSource.pick case final pick?)
            ComposerButton(
              hint: const Hint.key("Attach images", ""),
              glyph: Glyph.media,
              onTap: () {
                final scope = Caffeine.of(context);
                unawaited(() async {
                  // The picker is another app's window: desk is behind it.
                  scope.fire(carried, 1);
                  try {
                    final paths = await pick();
                    if (paths.isNotEmpty) {
                      await scope.fire(dropped, (tab, paths.toIList())).settled;
                    }
                  } finally {
                    scope.fire(carried, -1);
                  }
                }());
              },
            ),
          ComposerButton(
            hint: Hint.key(during ? "Queue" : "Send", "↩"),
            glyph: Glyph.send,
            onTap: () => context.fire(submitted, (tab, false)),
          ),
          if (during)
            ComposerButton(
              hint: const Hint.key("Interrupt", "Esc"),
              glyph: Glyph.stop,
              onTap: () => context.fire(interrupted, tab),
            ),
        ],
      ),
    ),
  );
}
