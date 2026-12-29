import "dart:io";
import "dart:typed_data";

import "package:caffeine/caffeine.dart";
import "package:desk/update/model/presence.dart";
import "package:desk/update/store/unsent.dart";
import "package:molt/molt.dart";

// The build tasks pass DESK_UPDATES as a --dart-define. Without it desk does
// not update itself, as when it runs from the working tree.
// ignore: do_not_use_environment
const updatesAt = String.fromEnvironment("DESK_UPDATES");

/// The owner tapped, and does not have to be away for it.
final updateTapped = Event<void>();

final tapped = Store<bool>.accum((ctx) {
  ctx
    ..on(updateTapped).set((_) => true)
    ..on(update).parallel((now) async* {
      if (now is Available || now is Current) {
        yield (_) => false;
      }
    });
  return false;
});

final presence = Store<Future<Presence?> Function()>.accum((_) => Presence.now);

/// Asks once more when the release is here: by then somebody may have come
/// back to the Mac, or begun to drag, dictate or write.
class CourteousInstaller extends Installer {
  const CourteousInstaller(this._free);

  final Future<bool> Function() _free;

  @override
  Future<bool> install(Uint8List document, File file) async =>
      await _free() && await super.install(document, file);

  @override
  Future<void> restart() async {
    await Presence.keep();
    await super.restart();
  }
}

const _patience = Duration(minutes: 2);

Set<StoreOverride> get updates => {
  updateFeed.overrideWith(
    Store.accum(
      (_) =>
          Feed(Uri.parse("$updatesAt/update-${Platform.operatingSystem}.txt")),
    ),
  ),
  if (Platform.isMacOS) ...onAMac,
  update,
};

Set<StoreOverride> get onAMac => {
  updateUnattended.overrideWith(
    Store.accum(
      (ctx) => () async {
        final now = await presence(ctx)();
        return now != null &&
            now.handsFree &&
            now.unseen &&
            !ctx.unsentMessage &&
            !ctx.halfTyped &&
            await updateInstaller(ctx).unattended();
      },
    ),
  ),
  updateInstaller.overrideWith(
    Store.accum(
      (ctx) => CourteousInstaller(() async {
        if (!ctx.read(tapped)) {
          return updateUnattended(ctx)();
        }
        final until = DateTime.now().add(_patience);
        while (ctx.halfTyped ||
            !((await presence(ctx)())?.handsFree ?? false)) {
          if (DateTime.now().isAfter(until)) {
            return false;
          }
          await Future<void>.delayed(const Duration(seconds: 1));
        }
        return true;
      }),
    ),
  ),
};
