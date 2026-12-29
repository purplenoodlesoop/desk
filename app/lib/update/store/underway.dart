import "dart:async";

import "package:caffeine/caffeine.dart";
import "package:desk/link/store/calls.dart";
import "package:desk/machine/model/machine.dart";
import "package:desk/machine/store/machines.dart";
import "package:desk/update/store/unsent.dart";

final _moved = Event<void>(debugLabel: "underwayMoved");

/// Whether a message, an order or an image is on its way to any machine.
final sendingNow = Store<bool>.accum((ctx) {
  final heard = <StreamSubscription<int>>[];
  void forget() {
    for (final one in heard) {
      unawaited(one.cancel());
    }
    heard.clear();
  }

  Iterable<Scope> scopes() sync* {
    for (final machine in ctx.read(machines)) {
      if (machine case Remote(:final scope)) {
        yield scope;
      }
    }
  }

  void follow() {
    forget();
    for (final scope in scopes()) {
      heard.add(scope.stream(underway).listen((_) => _moved(ctx)));
    }
  }

  bool now() =>
      (ctx.read(localMachine) && ctx.read(underway) > 0) ||
      scopes().any((scope) => scope.read(underway) > 0);

  ctx
    ..on(underway).run((_) => _moved(ctx))
    ..on(machines).run((_) {
      follow();
      _moved(ctx);
    })
    ..on(_moved).set((_) => now())
    ..on(ctx.dispose).run((_) => forget());
  follow();
  return now();
});

/// Whether an update cuts nothing off: all that was written is sent, and all
/// that was sent is there.
final nothingUnderway = Store<bool>.derive(
  (ctx) => !unsentMessage(ctx) && !halfTyped(ctx) && !sendingNow(ctx),
);
