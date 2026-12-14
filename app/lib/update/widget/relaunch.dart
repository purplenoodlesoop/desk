import "dart:async";

import "package:desk/app/press.dart";
import "package:desk/app/tone.dart";
import "package:desk/update/store/build.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

class RelaunchNotice extends StatelessWidget {
  const RelaunchNotice({super.key});

  @override
  Widget build(BuildContext context) {
    if (!context.state(installedBuild).newer) {
      return const SizedBox.shrink();
    }
    return Press(
      onTap: () => unawaited(context.fire(relaunched, null)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
        child: Row(
          spacing: 8,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: Tone.accent.color,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Expanded(
              child: Text(
                "Relaunch to update",
                style: TextStyle(fontSize: 12, color: Tone.soft.color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
