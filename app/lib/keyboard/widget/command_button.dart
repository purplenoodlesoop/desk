import "dart:async";

import "package:desk/app/glyph.dart";
import "package:desk/keyboard/model/aim.dart";
import "package:desk/keyboard/model/command.dart";
import "package:desk/keyboard/store/commands.dart";
import "package:desk/keyboard/widget/tip.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

class CommandButton extends StatelessWidget {
  const CommandButton({
    required this.command,
    required this.glyph,
    this.aim = const Aim.focused(),
    this.badge = 0,
    this.lit = false,
    this.small = false,
    super.key,
  });

  final Command command;
  final Glyph glyph;
  final Aim aim;
  final int badge;
  final bool lit;
  final bool small;

  @override
  Widget build(BuildContext context) => Tip.of(
    command,
    child: GlyphButton(
      glyph: glyph,
      badge: badge,
      lit: lit,
      small: small,
      onTap: () => unawaited(context.fire(aimed, (command, aim))),
    ),
  );
}
