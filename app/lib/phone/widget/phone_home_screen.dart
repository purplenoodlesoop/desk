import "dart:async";

import "package:auto_route/auto_route.dart";
import "package:desk/app/glyph.dart";
import "package:desk/app/tone.dart";
import "package:desk/machine/model/machine.dart";
import "package:desk/machine/widget/machine_set.dart";
import "package:desk/phone/phone_router.gr.dart";
import "package:desk/phone/store/folds.dart";
import "package:desk/phone/widget/machine_section.dart";
import "package:desk/phone/widget/needs_you.dart";
import "package:desk/phone/widget/phone_front.dart";
import "package:desk/phone/widget/update_banner.dart";
import "package:desk/status/widget/claude_news_lines.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

/// The phone's home: what needs the owner, then every machine's projects
/// and tabs.
@RoutePage()
class PhoneHomeScreen extends StatelessWidget {
  const PhoneHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final set = MachineSet.of(context);
    final machines = set?.machines ?? const IListConst<Machine>([]);
    final closed = context.state(folded);
    void fold(String key) => context.fire(foldToggled, key);
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 10, 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    "desk",
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: Tone.bright.color,
                    ),
                  ),
                ),
                GlyphButton(
                  glyph: Glyph.more,
                  onTap: () => unawaited(
                    context.router.push(const PhoneMachinesRoute()),
                  ),
                ),
              ],
            ),
          ),
          const ClaudeNewsLines(padding: EdgeInsets.fromLTRB(10, 0, 10, 6)),
          const UpdateBanner(),
          const PhoneFront(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 24),
              children: [
                const NeedsYou(),
                for (final machine in machines)
                  OnMachine(
                    machine: machine,
                    child: MachineSection(
                      name: machine.name,
                      folded: closed,
                      onFold: fold,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
