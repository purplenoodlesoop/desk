import "dart:async";

import "package:desk/app/ring.dart";
import "package:desk/app/tone.dart";
import "package:desk/machine/store/remote.dart";
import "package:desk/workspace/store/actions.dart";
import "package:flutter/services.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

/// Adding a project on another machine: its folders are not this Mac's, so
/// the folder's path on that machine is typed.
class FolderSheet extends StatelessWidget {
  const FolderSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final machine = context.state(remoteMachine);
    if (machine == null || !context.state(askingFolder)) {
      // Positioned even when shut: every machine's sheet shares one layer,
      // and an unpositioned empty box there sized that layer to nothing, so
      // another machine's open sheet could not be seen.
      return const Positioned(top: 0, left: 0, child: SizedBox.shrink());
    }
    void close() => unawaited(context.fire(folderAsked, false));
    return Positioned.fill(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: close,
        child: ColoredBox(
          color: Tone.ground.color.withValues(alpha: 0.5),
          child: Align(
            alignment: const Alignment(0, -0.55),
            child: GestureDetector(
              onTap: () {},
              child: Container(
                width: 520,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Tone.sheet.color,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: Tone.edge.color.ring(),
                ),
                child: CallbackShortcuts(
                  bindings: {
                    const SingleActivator(LogicalKeyboardKey.escape): close,
                  },
                  child: Container(
                    height: 38,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    alignment: Alignment.centerLeft,
                    decoration: BoxDecoration(
                      color: Tone.field.color,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: TextField(
                      autofocus: true,
                      style: const TextStyle(fontSize: 13.5),
                      cursorColor: Tone.accent.color,
                      decoration: InputDecoration.collapsed(
                        hintText: "Folder on $machine",
                        hintStyle: TextStyle(color: Tone.quiet.color),
                      ),
                      onSubmitted: (path) {
                        final folder = path.trim();
                        if (folder.isNotEmpty) {
                          unawaited(context.fire(projectAdded, folder));
                        }
                        close();
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
