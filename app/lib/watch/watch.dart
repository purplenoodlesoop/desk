import "package:caffeine/caffeine.dart";
import "package:desk/machine/store/machines.dart";
import "package:desk/phone/model/phone_notices.dart";
import "package:desk/phone/model/standing_notices.dart";
import "package:desk/phone/store/machine_list.dart";
import "package:desk/watch/model/waiting_shelf.dart";
import "package:desk/watch/model/watch_host.dart";
import "package:desk/watch/store/watch_scope.dart";
import "package:flutter/widgets.dart";

/// The Dart of the service that watches the machines on a phone. It has no
/// window, and may run for weeks without one.
final class Watch {
  const Watch();

  Future<void> begin() async {
    WidgetsFlutterBinding.ensureInitialized();
    const host = WatchHost();
    final (:opened, :held) = await host.begun();
    final shelf = WaitingShelf.instance;
    final standing = await const StandingNotices().take();
    // Whoever has just opened desk sees what waits, and it is not told.
    if (!opened || standing.isNotEmpty) {
      await shelf.read();
    }
    await PhoneNotices.instance.ready();
    await PhoneNotices.instance.showAgain(standing, waiting: shelf.all);
    final scope = Scope(
      overrides: watchOverrides(shelf: shelf, isHeld: held),
    );
    host.hear(
      opened: () => machineListAsked(scope),
      held: ({required isHeld}) => windowHolds(scope, isHeld),
    );
    scope.read(machines);
    // What the window said while this began.
    windowHolds(scope, (await host.begun()).held);
  }
}
