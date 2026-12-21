import "package:caffeine/caffeine.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

final paletteToggled = Event<bool>(debugLabel: "paletteToggled");
final newTabToggled = Event<String>(debugLabel: "newTabToggled");
final newTabClosed = Event<void>(debugLabel: "newTabClosed");
final findOpened = Event<String>(debugLabel: "findOpened");
final findTyped = Event<(String, String)>(debugLabel: "findTyped");
final findClosed = Event<String>(debugLabel: "findClosed");
final expandToggled = Event<String>(debugLabel: "expandToggled");

final shortcutsToggled = Event<bool>(debugLabel: "shortcutsToggled");

final shortcutsOpen = Store<bool>.accum((ctx) {
  ctx.on(shortcutsToggled, (open) async* {
    yield open;
  });
  return false;
}, debugLabel: "shortcutsOpen");

final paletteOpen = Store<bool>.accum((ctx) {
  ctx.on(paletteToggled, (open) async* {
    yield open;
  });
  return false;
}, debugLabel: "paletteOpen");

final newTabFor = Store<String?>.accum((ctx) {
  ctx
    ..on(newTabToggled, (project) async* {
      yield ctx.current == project ? null : project;
    })
    ..on(newTabClosed, (_) async* {
      yield null;
    });
  return null;
}, debugLabel: "newTabFor");

final finding = Store<IMap<String, String>>.accum((ctx) {
  ctx
    ..on(findOpened, (tab) async* {
      yield ctx.current.add(tab, ctx.current[tab] ?? "");
    })
    ..on(findTyped, (typed) async* {
      yield ctx.current.add(typed.$1, typed.$2);
    })
    ..on(findClosed, (tab) async* {
      yield ctx.current.remove(tab);
    });
  return const IMapConst({});
}, debugLabel: "finding");

final expanded = Store<ISet<String>>.accum((ctx) {
  ctx.on(expandToggled, (key) async* {
    yield ctx.current.contains(key)
        ? ctx.current.remove(key)
        : ctx.current.add(key);
  });
  return const ISetConst({});
}, debugLabel: "expanded");
