import "dart:async";

import "package:caffeine/caffeine.dart";
import "package:desk/attention/store/window_focus.dart";
import "package:desk/link/store/device_key.dart";
import "package:desk/phone/store/machine_list.dart";
import "package:desk/update/store/underway.dart";
import "package:desk/watch/model/watch_host.dart";
import "package:flutter/services.dart";

final watchHost = Store<WatchHost>.accum((_) => const WatchHost());

final _wanted = Event<void>(debugLabel: "watchWanted");

/// The window's side of the service: starts it each time desk comes to the
/// front, tells it of another list of machines, and of what an update must not
/// cut off.
final watching = Store<bool>.accum((ctx) {
  final host = watchHost(ctx);
  void hold() => unawaited(host.hold(isHeld: !ctx.read(nothingUnderway)));

  ctx
    ..on(windowFocused).run((focused) {
      if (focused) {
        _wanted(ctx);
      }
    })
    ..on(machinesKept).run((_) => _wanted(ctx))
    ..on(nothingUnderway).run((_) => hold())
    ..on(_wanted).queue((_) async* {
      // The two would make a key each.
      await deviceKey(ctx);
      try {
        await host.watch();
      } on PlatformException {
        // desk left the front meanwhile; it is started when it is back.
        return;
      }
    });
  hold();
  _wanted(ctx);
  return true;
});
