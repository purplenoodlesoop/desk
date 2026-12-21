import "dart:async";

import "package:caffeine/caffeine.dart";
import "package:desk/app/emoji.dart";
import "package:desk/app/press.dart";
import "package:desk/app/ring.dart";
import "package:desk/app/tone.dart";
import "package:desk/claude/store/jumps.dart";
import "package:desk/keyboard/store/overlays.dart";
import "package:desk/keyboard/widget/keystroke.dart";
import "package:desk/machine/model/machine.dart";
import "package:desk/machine/store/machines.dart";
import "package:desk/machine/widget/machine_set.dart";
import "package:desk/palette/model/jump.dart";
import "package:desk/palette/store/palette.dart";
import "package:desk/workspace/store/actions.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter/services.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

class Palette extends StatelessWidget {
  const Palette({super.key});

  @override
  Widget build(BuildContext context) {
    if (!context.state(paletteOpen)) {
      return const SizedBox.shrink();
    }
    final field = context.state(paletteQuery);
    return Positioned.fill(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => unawaited(context.fire(paletteToggled, false)),
        child: ColoredBox(
          color: Tone.ground.color.withValues(alpha: 0.5),
          child: Align(
            alignment: const Alignment(0, -0.55),
            child: GestureDetector(
              onTap: () {},
              child: ValueListenableBuilder(
                valueListenable: field,
                builder: (context, value, _) => _Panel(query: value.text),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Panel extends StatefulWidget {
  const _Panel({required this.query});

  final String query;

  @override
  State<_Panel> createState() => _PanelState();
}

/// The palette searches every machine's conversations: what is typed goes
/// to each machine, and each machine's hits come back here, named after it.
class _PanelState extends State<_Panel> {
  final List<StreamSubscription<Object?>> _listening = [];
  IList<(Machine, Scope)> _elsewhere = const IListConst([]);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final set = MachineSet.of(context);
    final others = set == null || !set.several
        ? const IListConst<(Machine, Scope)>([])
        : [
            for (final machine in set.machines)
              if (machine.name != set.active) (machine, set.scopeOf(machine)),
          ].lock;
    if (others.map((each) => each.$1.name).toList().join() ==
        _elsewhere.map((each) => each.$1.name).toList().join()) {
      return;
    }
    _stopListening();
    _elsewhere = others;
    for (final (_, scope) in others) {
      scope.read(paletteHits);
      _listening
        ..add(scope.stream(paletteHits).listen((_) => _changed()))
        ..add(scope.stream(workspace).listen((_) => _changed()));
    }
  }

  @override
  void didUpdateWidget(_Panel old) {
    super.didUpdateWidget(old);
    if (old.query != widget.query) {
      for (final (_, scope) in _elsewhere) {
        unawaited(scope.fire(paletteTyped, widget.query));
      }
    }
  }

  void _changed() {
    if (mounted) {
      setState(() {});
    }
  }

  void _stopListening() {
    for (final each in _listening) {
      unawaited(each.cancel());
    }
    _listening.clear();
  }

  @override
  void dispose() {
    _stopListening();
    super.dispose();
  }

  /// A hit on another machine: that machine becomes the active one, then
  /// shows the tab and brings the message into view.
  void _chooseElsewhere(HitJump hit) {
    final set = MachineSet.read(context);
    final found = _elsewhere.where((each) => each.$1.name == hit.machine);
    if (set == null || found.isEmpty) {
      return;
    }
    final scope = found.first.$2;
    unawaited(context.fire(paletteToggled, false));
    unawaited(set.app.fire(machineChosen, hit.machine));
    unawaited(scope.fire(tabRevealed, hit.hit.tabId));
    unawaited(scope.fire(jumpWanted, (hit.hit.tabId, hit.hit.itemId)));
  }

  @override
  Widget build(BuildContext context) {
    final query = widget.query;
    final entries = context
        .state(paletteEntries)
        .forQuery(query)
        .addAll(
          context.state(workspace).hitsFor(query, context.state(paletteHits)),
        )
        .addAll([
          for (final (machine, scope) in _elsewhere)
            ...scope
                .read(workspace)
                .hitsFor(query, scope.read(paletteHits), machine: machine.name),
        ]);
    final selected = entries.isEmpty
        ? 0
        : context.state(paletteSelection).clamp(0, entries.length - 1);
    void chosen(Jump? entry) => entry is HitJump && entry.machine.isNotEmpty
        ? _chooseElsewhere(entry)
        : unawaited(context.fire(paletteChosen, entry));
    void choose() => chosen(entries.isEmpty ? null : entries[selected]);
    return Container(
      width: 520,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Tone.sheet.color,
        borderRadius: BorderRadius.circular(12),
        boxShadow: Tone.edge.color.ring(),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [
          CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.escape): () =>
                  unawaited(context.fire(paletteToggled, false)),
              const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
                  unawaited(context.fire(paletteMoved, 1)),
              const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
                  unawaited(context.fire(paletteMoved, -1)),
              const SingleActivator(LogicalKeyboardKey.enter): choose,
            },
            child: Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: Tone.field.color,
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.centerLeft,
              child: TextField(
                controller: context.state(paletteQuery, listen: false),
                autofocus: true,
                style: const TextStyle(fontSize: 13.5),
                cursorColor: Tone.accent.color,
                onChanged: (text) {
                  unawaited(context.fire(paletteMoved, 0));
                  unawaited(context.fire(paletteTyped, text));
                },
                decoration: const InputDecoration.collapsed(hintText: null),
              ),
            ),
          ),
          for (final (index, entry) in entries.indexed)
            _Row(
              entry: entry,
              selected: index == selected,
              onTap: () => chosen(entry),
            ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.entry,
    required this.selected,
    required this.onTap,
  });

  final Jump entry;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Press(
    onTap: onTap,
    decoration: BoxDecoration(
      color: selected ? Tone.chip.color : Tone.chip.color.withValues(alpha: 0),
      borderRadius: BorderRadius.circular(7),
    ),
    child: Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        spacing: 10,
        children: [
          Expanded(
            child: Text.rich(
              emojiSpan(entry.label),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                color: selected ? Tone.bright.color : Tone.text.color,
              ),
            ),
          ),
          switch (entry) {
            CommandJump(:final command) => Keystroke(command),
            _ => Text(
              entry.detail,
              style: TextStyle(fontSize: 11.5, color: Tone.quiet.color),
            ),
          },
        ],
      ),
    ),
  );
}
