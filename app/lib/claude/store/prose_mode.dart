import "package:caffeine/caffeine.dart";

final plainToggled = Event<void>(debugLabel: "plainToggled");

/// Whether replies render as plain text instead of markdown, to compare how
/// smoothly desk moves without the markdown renderer.
final plainProse = Store<bool>.accum((ctx) {
  ctx.on(plainToggled, (_) async* {
    yield !ctx.current;
  });
  return false;
}, debugLabel: "plainProse");
