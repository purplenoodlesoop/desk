import "package:caffeine/caffeine.dart";

final paneHovered = Event<(String, bool)>(debugLabel: "paneHovered");

final hoveredPane = Store<String?>.accum((ctx) {
  ctx.on(paneHovered, (hover) async* {
    final (tab, inside) = hover;
    if (inside) {
      yield tab;
    } else if (ctx.current == tab) {
      yield null;
    }
  });
  return null;
}, debugLabel: "hoveredPane");
