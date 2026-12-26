import "package:caffeine/caffeine.dart";

final paneHovered = Event<(String, bool)>();

final hoveredPane = Store<String?>.accum((ctx) {
  ctx.on(paneHovered).parallel((hover) async* {
    final (tab, inside) = hover;
    if (inside) {
      yield (_) => tab;
    } else if (ctx.current == tab) {
      yield (_) => null;
    }
  });
  return null;
});
