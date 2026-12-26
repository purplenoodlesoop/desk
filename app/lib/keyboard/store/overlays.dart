import "package:caffeine/caffeine.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

final paletteToggled = Event<bool>();
final newTabToggled = Event<String>();
final newTabClosed = Event<void>();
final findOpened = Event<String>();
final findTyped = Event<(String, String)>();
final findClosed = Event<String>();
final expandToggled = Event<String>();

final shortcutsToggled = Event<bool>();

final shortcutsOpen = Store<bool>.accum((ctx) {
  ctx.on(shortcutsToggled).set((open) => open);
  return false;
});

final paletteOpen = Store<bool>.accum((ctx) {
  ctx.on(paletteToggled).set((open) => open);
  return false;
});

final newTabFor = Store<String?>.accum((ctx) {
  ctx
    ..on(newTabToggled)
        .set((project) => ctx.current == project ? null : project)
    ..on(newTabClosed).set((_) => null);
  return null;
});

final finding = Store<IMap<String, String>>.accum((ctx) {
  ctx
    ..on(findOpened).set((tab) => ctx.current.add(tab, ctx.current[tab] ?? ""))
    ..on(findTyped).set((typed) => ctx.current.add(typed.$1, typed.$2))
    ..on(findClosed).set((tab) => ctx.current.remove(tab));
  return const IMapConst({});
});

final expanded = Store<ISet<String>>.accum((ctx) {
  ctx
      .on(expandToggled)
      .set(
        (key) => ctx.current.contains(key)
            ? ctx.current.remove(key)
            : ctx.current.add(key),
      );
  return const ISetConst({});
});
