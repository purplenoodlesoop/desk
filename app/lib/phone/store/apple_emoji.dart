import "dart:async";

import "package:caffeine/caffeine.dart";
import "package:desk/link/model/link.dart";
import "package:desk/link/store/link.dart";
import "package:desk/machine/model/machine.dart";
import "package:desk/machine/store/machines.dart";
import "package:desk/phone/model/apple_emoji.dart";
import "package:desk/phone/model/folders.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

final _reached = Event<String>();
final _begun = Event<void>();

/// Whether the Mac's emoji are there. While they are not, each machine is
/// asked for them as soon as it is linked.
final appleEmojiLoaded = Store<bool>.accum((ctx) {
  final links = <StreamSubscription<Link>>[];
  void leave() {
    for (final one in links) {
      unawaited(one.cancel());
    }
    links.clear();
  }

  void follow(IList<Machine> all) {
    leave();
    for (final machine in all) {
      if (machine case Remote(:final name, :final scope)) {
        void seen(Link now) {
          if (now is Up) {
            _reached(ctx, name);
          }
        }

        links.add(scope.stream(link).listen(seen));
        seen(scope.read(link));
      }
    }
  }

  Future<bool> kept([String? address]) async {
    try {
      final own = AppleEmoji.keptIn(await Folders.files);
      if (own.existsSync() ||
          address != null && await AppleEmoji.fetch(address, own)) {
        await AppleEmoji.load(own);
        leave();
        return true;
      }
    } on Exception {
      // No folder, as in tests: the system's emoji stay.
    }
    return false;
  }

  ctx
    ..on(machines).run((all) {
      if (!ctx.current) {
        follow(all);
      }
    })
    ..on(ctx.dispose).run((_) => leave())
    ..on(_begun).queue((_) async* {
      if (await kept()) {
        yield (_) => true;
      }
    })
    ..on(_reached).queue((machine) async* {
      if (!ctx.current && await kept(machineAddresses(ctx)[machine])) {
        yield (_) => true;
      }
    });
  _begun(ctx);
  follow(ctx.read(machines));
  return false;
});
