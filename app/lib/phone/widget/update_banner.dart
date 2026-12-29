import "package:desk/app/tone.dart";
import "package:desk/update/store/updating.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";
import "package:molt/molt.dart";

/// A newer desk, when there is one: a tap downloads and installs it.
class UpdateBanner extends StatelessWidget {
  const UpdateBanner({super.key});

  @override
  Widget build(BuildContext context) {
    if (updatesAt.isEmpty) {
      return const SizedBox.shrink();
    }
    final (text, tappable) = switch (context.state(update)) {
      Available() => ("A newer desk is out: tap to install it", true),
      Fetching(:final progress) => (
        "Downloading the newer desk, ${(progress * 100).round()} %",
        false,
      ),
      Installing() => ("Installing the newer desk…", false),
      Failed(:final error) when context.state(tapped) => (
        "The update failed: $error",
        false,
      ),
      Current() || Failed() => ("", false),
    };
    if (text.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 6),
      child: Material(
        color: Tone.accentWash.color,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: tappable
              ? () => context
                  ..fire(updateTapped, null)
                  ..fire(updateWanted, null)
              : null,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Text(text, style: TextStyle(color: Tone.bright.color)),
          ),
        ),
      ),
    );
  }
}
