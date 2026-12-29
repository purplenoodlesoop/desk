import "dart:async";

import "package:caffeine/caffeine.dart";
import "package:desk/app/appearance.dart";
import "package:desk/attention/store/report.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/link/model/device_key.dart";
import "package:desk/link/store/desk.dart";
import "package:desk/link/store/device_key.dart";
import "package:desk/link/store/link.dart";
import "package:desk/machine/model/address.dart";
import "package:desk/machine/model/machine.dart";
import "package:desk/machine/store/background.dart";
import "package:desk/machine/store/remote.dart";
import "package:desk/machine/store/screen.dart";
import "package:desk/phone/store/seen.dart";
import "package:desk/status/store/claude_news.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

final appearanceMirrored = Event<Appearance>();

final machineAddresses = Store<IMap<String, String>>.accum(
  (_) => const MachineFile().read(),
);

/// Whether the app runs beside a deskd of its own, as on a Mac. The phone
/// has none: every machine is remote, and no window of its own is kept.
final localMachine = Store<bool>.accum((_) => true);

Firing _nowhere<T>(Event<T> event, T value) => Firing(Future.value());

/// Opens a machine: its root scope, connected from then on.
final machineOpener = Store<Scope Function(String name, Address address)>.accum(
  (ctx) => (name, address) {
    final local = localMachine(ctx);
    return address.open(
      name: name,
      look: appearance(ctx),
      cycle: () => appearanceCycled(ctx).settled,
      here: local ? ctx.fire : _nowhere,
      reportsView: local,
      key: deviceKey(ctx),
    );
  },
);

/// Every deskd desk connects to: this Mac's first, then the others, each in
/// a root scope of its own, so no store of one machine is shared with
/// another. The look is the app's: each machine's scope mirrors it and
/// hands a change back. A machine whose address stays the same stays connected
/// when the list changes.
final machines = Store<IList<Machine>>.accum((ctx) {
  final local = localMachine(ctx);
  var open = <String, (String, Scope)>{}.lock;
  IList<Machine> listed() {
    final before = open;
    open = IMap({
      for (final MapEntry(:key, :value) in machineAddresses(ctx).entries)
        if (value.address case final address?
            when !local || key != Machine.thisMac)
          key: switch (before[key]) {
            final kept? when kept.$1 == value => kept,
            _ => (value, machineOpener(ctx)(key, address)),
          },
    });
    final scopes = open.values.map((each) => each.$2).toSet();
    final gone = before.values
        .map((each) => each.$2)
        .where((scope) => !scopes.contains(scope))
        .toList();
    if (gone.isNotEmpty) {
      // Once the screen has been drawn without them.
      Timer(const Duration(seconds: 1), () {
        for (final scope in gone) {
          scope.dispose();
        }
      });
    }
    return [
      if (local) const Machine.local(),
      for (final MapEntry(:key, :value) in open.entries)
        Remote(name: key, scope: value.$2),
    ].lock;
  }

  ctx
    ..on(machineAddresses).set((_) => listed())
    ..on(appearance).run((look) {
      for (final (_, scope) in open.values) {
        scope.fire(appearanceMirrored, look);
      }
    })
    ..on(ctx.dispose).run((_) {
      for (final (_, scope) in open.values) {
        scope.dispose();
      }
    });
  return listed();
});

extension on Address {
  Scope open({
    required String name,
    required Appearance look,
    required Future<void> Function() cycle,
    required Firing Function<T>(Event<T> event, T value) here,
    required bool reportsView,
    required Future<DeviceKey?> key,
  }) {
    final scope = Scope(
      overrides: {
        // What a window shows is told by the window; the phone has none, and
        // says which tab is read there instead (phoneSeen). The service that
        // watches the machines on a phone tells the owner, and notices a dead
        // connection while nobody looks at the window.
        if (!reportsView) ...{
          viewReport.overrideWith(Store.accum((_) => ReportViewRequest())),
          newsBell.overrideWith(Store.accum((_) => null)),
          heartbeat.overrideWith(heartbeatInFront),
        },
        deviceKey.overrideWith(Store.accum((_) => key)),
        desk.overrideWith(Desk.at(host, port)),
        remoteMachine.overrideWith(Store.accum((_) => name)),
        screen.overrideWith(
          Store.accum((_) => Screen.remote(machine: name, toWindow: here)),
        ),
        appearance.overrideWith(
          Store<Appearance>.accum((ctx) {
            ctx
              ..on(appearanceMirrored).set((next) => next)
              ..on(appearanceCycled).parallel((_) async* {
                await cycle();
              });
            return look;
          }, debugLabel: "appearance of $host"),
        ),
      },
    );
    if (!reportsView) {
      scope.read(phoneSeen);
    }
    return scope
      ..read(appearance)
      ..read(screenWindow)
      ..read(screenTidy)
      ..read(askingFolder)
      ..wake(here: false)
      ..read(link);
  }
}
