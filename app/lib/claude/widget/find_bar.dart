import "dart:async";

import "package:desk/app/glyph.dart";
import "package:desk/app/tone.dart";
import "package:desk/keyboard/model/hint.dart";
import "package:desk/keyboard/store/overlays.dart";
import "package:desk/keyboard/widget/tip.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter/services.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

class FindBar extends StatelessWidget {
  const FindBar({
    required this.tab,
    required this.count,
    this.onNext,
    this.onPrevious,
    super.key,
  });

  final String tab;
  final String count;
  final VoidCallback? onNext;
  final VoidCallback? onPrevious;

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {
      const SingleActivator(LogicalKeyboardKey.escape): () =>
          unawaited(context.fire(findClosed, tab)),
      const SingleActivator(LogicalKeyboardKey.enter, shift: true): () =>
          onPrevious?.call(),
    },
    child: Container(
      height: 30,
      margin: const EdgeInsets.fromLTRB(10, 0, 10, 6),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Tone.field.color,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        spacing: 8,
        children: [
          Expanded(
            child: TextField(
              cursorOpacityAnimates: false,
              autofocus: true,
              style: const TextStyle(fontSize: 12.5),
              decoration: InputDecoration.collapsed(
                hintText: "Find",
                hintStyle: TextStyle(color: Tone.quiet.color),
              ),
              onChanged: (query) =>
                  unawaited(context.fire(findTyped, (tab, query))),
              onEditingComplete: () => onNext?.call(),
            ),
          ),
          Text(
            count,
            style: TextStyle(fontSize: 11.5, color: Tone.quiet.color),
          ),
          _Action(
            glyph: Glyph.up,
            hint: const Hint.key("Previous", "⇧↩"),
            onTap: onPrevious,
          ),
          _Action(
            glyph: Glyph.down,
            hint: const Hint.key("Next", "↩"),
            onTap: onNext,
          ),
          _Action(
            glyph: Glyph.close,
            hint: const Hint.key("Close", "Esc"),
            onTap: () => unawaited(context.fire(findClosed, tab)),
          ),
        ],
      ),
    ),
  );
}

class _Action extends StatelessWidget {
  const _Action({required this.glyph, required this.hint, required this.onTap});

  final Glyph glyph;
  final Hint hint;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Tip(
    hints: IList([hint]),
    child: GlyphButton(glyph: glyph, onTap: onTap, small: true),
  );
}
