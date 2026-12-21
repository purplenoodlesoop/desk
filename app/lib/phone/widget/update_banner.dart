import "dart:async";

import "package:desk/app/tone.dart";
import "package:desk/phone/model/phone_update.dart";
import "package:desk/phone/store/update.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

/// A newer desk, when there is one: a tap downloads and installs it.
class UpdateBanner extends StatelessWidget {
  const UpdateBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final (text, tappable) = switch (context.state(phoneUpdate)) {
      Current() => ("", false),
      Available() => ("A newer desk is out: tap to install it", true),
      Fetching() => ("Downloading the newer desk…", false),
      Failed(:final reason) => ("The update failed: $reason", false),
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
              ? () => unawaited(context.fire(updateWanted, null))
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
