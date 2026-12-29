import "package:caffeine/caffeine.dart";
import "package:desk/claude/model/composer.dart";
import "package:desk/claude/store/composers.dart";
import "package:desk/machine/model/machine.dart";
import "package:desk/machine/store/machines.dart";
import "package:flutter/widgets.dart";

extension Unsent on StoreAcc<Object?> {
  Iterable<Composer> get _composers => [
    if (read(localMachine)) read(composers),
    for (final machine in read(machines))
      if (machine case Remote(:final scope)) scope.read(composers),
  ].expand((all) => all.values);

  /// A message that is written and not sent, on any machine.
  bool get unsentMessage => _composers.any(
    (composer) => composer.field.text.isNotEmpty || composer.images.isNotEmpty,
  );

  /// Text in a field that is no message's. deskd keeps what is typed into a
  /// message, but nobody keeps this.
  bool get halfTyped {
    final focus = FocusManager.instance.primaryFocus;
    final field = focus?.context
        ?.findAncestorStateOfType<EditableTextState>()
        ?.textEditingValue;
    return field != null &&
        field.text.isNotEmpty &&
        !_composers.any((composer) => composer.focus == focus);
  }
}
