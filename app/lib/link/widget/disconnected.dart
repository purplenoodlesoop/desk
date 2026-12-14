import "package:desk/app/family.dart";
import "package:desk/app/tone.dart";
import "package:desk/app/when.dart";
import "package:desk/link/model/link.dart";
import "package:material_ui/material_ui.dart";

class Disconnected extends StatelessWidget {
  const Disconnected({required this.link, super.key});

  final Link link;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: switch (link) {
          Down(:final reason, :final detail, :final retryAt) => [
            Text(
              reason,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
            Text(
              "desk shows your projects once it reaches deskd. Next attempt "
              "at ${retryAt.clock}.",
              style: TextStyle(
                fontSize: 13.5,
                color: Tone.prose.color,
                height: 1.55,
              ),
            ),
            Text(
              detail,
              style: TextStyle(
                fontFamily: Family.mono.name,
                fontSize: 12,
                color: Tone.muted.color,
              ),
            ),
          ],
          Connecting() || Up() => [
            Text(
              "Connecting to deskd…",
              style: TextStyle(fontSize: 13.5, color: Tone.muted.color),
            ),
          ],
        },
      ),
    ),
  );
}
