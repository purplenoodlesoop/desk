import "dart:async";

import "package:caffeine/caffeine.dart";
import "package:desk/machine/store/remote.dart";
import "package:desk/phone/model/alert.dart";
import "package:desk/phone/model/phone_notices.dart";
import "package:desk/watch/model/waiting_shelf.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

/// How an alert reaches the owner: the phone's notification, unless a test
/// says otherwise.
final alertShown = Store<Future<void> Function(Alert)>.accum(
  (_) => PhoneNotices.instance.show,
);

/// What was told before this start, if anything keeps it.
final waitingShelf = Store<WaitingShelf?>.accum((_) => null);

/// The tabs of this machine that need the owner, with an alert for each that
/// starts to. Where nothing is known from before it begins with the first
/// snapshot, so what already waited when the phone connected stays quiet.
final needingAlerts = Store<ISet<String>?>.accum((ctx) {
  final machine = remoteMachine(ctx) ?? "";
  final shelf = waitingShelf(ctx);
  ctx.on(deskWorkspace).queue((next) async* {
    final before = ctx.current;
    final now = next.waiting;
    if (before != null) {
      final show = alertShown(ctx);
      for (final alert in newlyNeeding(machine, before, next)) {
        await show(alert);
      }
    }
    if (now != before) {
      yield (_) => now;
      unawaited(shelf?.keep(machine, now));
    }
  });
  final now = deskWorkspace(ctx);
  return shelf?.of(machine) ?? (now.projects.isEmpty ? null : now.waiting);
});
