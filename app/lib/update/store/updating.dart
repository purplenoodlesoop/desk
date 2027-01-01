import "dart:async";
import "dart:io";
import "dart:typed_data";

import "package:caffeine/caffeine.dart";
import "package:desk/phone/model/standing_notices.dart";
import "package:desk/update/model/presence.dart";
import "package:desk/update/store/underway.dart";
import "package:desk/update/store/unsent.dart";
import "package:molt/molt.dart";

// The build passes both as a --dart-define: where the files of updates are, and
// which service tells of them. Without them desk does not update itself, as
// when it runs from the working tree.
// ignore: do_not_use_environment
const updateFiles = String.fromEnvironment("DESK_UPDATES");
// The same.
// ignore: do_not_use_environment
const updateLine = String.fromEnvironment("DESK_UPDATE_LINE");
const updatesItself = updateFiles != "" && updateLine != "";

/// The owner tapped, and does not have to be away for it.
final updateTapped = Event<void>();

final _waitingFor = Event<String?>();

/// The native installer has not started while a manual relaunch is held.
final relaunchWait = Store<String?>.accum((ctx) {
  ctx.on(_waitingFor).set((reason) => reason);
  return null;
});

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

/// Says when the presence may be another.
final presenceChanges = Store<Stream<void> Function()>.accum(
  (_) => Presence.changes,
);

/// Whether nothing is being written that a new desk would not have.
final nothingWritten = Store<bool>.derive(
  (ctx) => !unsentMessage(ctx) && !halfTyped(ctx),
);

/// Asks once more when the release is here: by then somebody may have come
/// back to the Mac, or begun to drag, dictate or write.
class CourteousInstaller extends Installer {
  const CourteousInstaller({
    required this.isTapped,
    required this.isUnwatched,
    required this.handsComeFree,
  });

  final bool Function() isTapped;

  /// Whether desk may be replaced where nobody asked for it, as far as can be
  /// said besides how long nobody has touched the Mac.
  final Future<bool> Function() isUnwatched;
  final Future<bool> Function() handsComeFree;

  @override
  Future<bool> unattended() async =>
      await isUnwatched() && await super.unattended();

  @override
  Future<bool> install(Uint8List document, File file) async =>
      await (isTapped() ? handsComeFree() : unattended()) &&
      await super.install(document, file);

  @override
  Future<void> restart() async {
    await Presence.keep();
    await super.restart();
  }
}

/// How long desk waits for the one who tapped to end what their hands do.
const _patience = Duration(minutes: 2);

/// On a phone, where Android takes them away as it replaces desk.
StoreOverride get keepingNotices =>
    updateInstaller.overrideWith(Store.accum((_) => const KeepingInstaller()));

/// Where desk hears of its releases and has their files from.
StoreOverride get updateSource => updateFeed.overrideWith(
  Store.accum(
    (_) => Feed(
      push: Uri.parse("$updateLine/${Platform.operatingSystem}"),
      files: Uri.parse(updateFiles),
    ),
  ),
);

Set<StoreOverride> get updates => {
  updateSource,
  if (Platform.isMacOS) ...onAMac else ...onAPhone,
  update,
};

Set<StoreOverride> get onAPhone => {
  updateFree.overrideWith(nothingUnderway),
  keepingNotices,
};

Set<StoreOverride> get onAMac => {
  updateFree.overrideWith(nothingWritten),
  updateInstaller.overrideWith(
    Store.accum((ctx) {
      final written = StreamController<void>.broadcast();
      ctx
        ..on(halfTyped).run((_) => written.add(null))
        ..on(ctx.dispose).run((_) => unawaited(written.close()));
      return CourteousInstaller(
        isTapped: () => ctx.read(tapped),
        isUnwatched: () async {
          final now = await presence(ctx)();
          return now != null &&
              now.handsFree &&
              now.unseen &&
              ctx.read(nothingWritten);
        },
        handsComeFree: () async {
          final free = Completer<bool>();
          var generation = 0;
          Future<void> look() async {
            final seen = ++generation;
            final now = await presence(ctx)();
            if (free.isCompleted || seen != generation) {
              return;
            }
            if (now == null) {
              free.complete(false);
              return;
            }
            // The user's tap is deliberate. A system-wide microphone flag
            // and recent keystrokes in other apps only govern silent updates.
            final reason = ctx.read(halfTyped)
                ? "Finish editing the field to relaunch"
                : now.dragging
                ? "Release the mouse button to relaunch"
                : null;
            ctx.fire(_waitingFor, reason);
            if (reason == null) {
              free.complete(true);
            }
          }

          final heard = [
            for (final news in [written.stream, presenceChanges(ctx)()])
              news.listen((_) => look()),
          ];
          unawaited(look());
          try {
            return await free.future.timeout(_patience, onTimeout: () => false);
          } finally {
            generation++;
            ctx.fire(_waitingFor, null);
            for (final one in heard) {
              unawaited(one.cancel());
            }
          }
        },
      );
    }),
  ),
};
