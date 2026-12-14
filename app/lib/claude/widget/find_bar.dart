import "dart:async";

import "package:desk/app/tone.dart";
import "package:desk/keyboard/store/overlays.dart";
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
        ],
      ),
    ),
  );
}
