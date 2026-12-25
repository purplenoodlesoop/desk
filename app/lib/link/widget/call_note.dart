import "package:desk/app/tone.dart";
import "package:desk/link/model/link.dart";
import "package:desk/link/store/calls.dart";
import "package:desk/link/store/link.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

/// What the owner should know of what they asked: that it failed, that it
/// takes long, or that the machine cannot be reached at all.
class CallNote extends StatelessWidget {
  const CallNote({super.key});

  @override
  Widget build(BuildContext context) {
    final failed = context.state(fault);
    final late = context.state(lagging);
    final note = switch (context.state(link)) {
      _ when failed != null =>
        "Could not ${failed.what}: ${failed.failure.plain}",
      Down(:final reason) => reason,
      _ when late.isNotEmpty => "Still trying to ${late.first.what}…",
      Up() || Connecting() => "",
    };
    return note.isEmpty
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.fromLTRB(18, 2, 18, 6),
            child: Text(
              note,
              style: TextStyle(fontSize: 12.5, color: Tone.amber.color),
            ),
          );
  }
}
