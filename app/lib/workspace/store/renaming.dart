import "package:caffeine/caffeine.dart";

final renameStarted = Event<String>(debugLabel: "renameStarted");
final renameEnded = Event<void>(debugLabel: "renameEnded");

final renaming = Store<String?>.accum((ctx) {
  ctx
    ..on(renameStarted, (id) async* {
      yield id;
    })
    ..on(renameEnded, (_) async* {
      yield null;
    });
  return null;
}, debugLabel: "renaming");
