import "dart:async";

import "package:desk/app/glyph.dart";
import "package:desk/keyboard/model/aim.dart";
import "package:desk/keyboard/model/command.dart";
import "package:desk/keyboard/model/hint.dart";
import "package:desk/keyboard/store/commands.dart";
import "package:desk/keyboard/widget/tip.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

class CommandButton extends StatelessWidget {
  const CommandButton({
    required this.command,
    required this.glyph,
    this.aim = const Aim.focused(),
    this.badge = 0,
    this.lit = false,
    this.active = false,
    this.label,
    this.small = false,
    super.key,
  });

  final Command command;
  final Glyph glyph;
  final Aim aim;
  final int badge;
  final bool lit;
  final bool active;

  /// What the hint calls the command now, when its state changes what it
  /// does (Unzoom for a zoom that is on); the command's own label otherwise.
  final String? label;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final button = GlyphButton(
      glyph: glyph,
      badge: badge,
      lit: lit,
      active: active,
      small: small,
      onTap: () => unawaited(context.fire(aimed, (command, aim))),
    );
    final label = this.label;
    return label == null
        ? Tip.of(command, child: button)
        : Tip(hints: IList([Hint.key(label, command.keys)]), child: button);
  }
}
