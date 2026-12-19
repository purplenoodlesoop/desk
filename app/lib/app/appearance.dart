import "dart:io";

import "package:caffeine/caffeine.dart";
import "package:desk/app/glyph.dart";
import "package:desk/link/store/desk.dart";
import "package:material_ui/material_ui.dart";

/// Which look desk shows: the macOS appearance, or always dark or light.
enum Appearance {
  system("System", Glyph.system),
  dark("Dark", Glyph.dark),
  light("Light", Glyph.light);

  const Appearance(this.label, this.glyph);

  final String label;
  final Glyph glyph;

  Appearance get next => values[(index + 1) % values.length];

  Brightness brightness(Brightness platform) => switch (this) {
    system => platform,
    dark => Brightness.dark,
    light => Brightness.light,
  };
}

final appearanceCycled = Event<void>(debugLabel: "appearanceCycled");

/// The chosen look, kept in desk's directory across launches.
final appearance = Store<Appearance>.accum((ctx) {
  ctx.on(appearanceCycled, (_) async* {
    final next = ctx.current.next;
    yield next;
    await _file.parent.create(recursive: true);
    await _file.writeAsString(next.name);
  });
  return _saved();
}, debugLabel: "appearance");

File get _file => File("${Desk.home}/appearance");

Appearance _saved() {
  try {
    final name = _file.readAsStringSync().trim();
    return Appearance.values.firstWhere(
      (look) => look.name == name,
      orElse: () => Appearance.system,
    );
  } on FileSystemException {
    return Appearance.system;
  }
}
