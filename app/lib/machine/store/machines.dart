import "dart:async";

import "package:caffeine/caffeine.dart";
import "package:desk/app/appearance.dart";
import "package:desk/link/store/desk.dart";
import "package:desk/link/store/link.dart";
import "package:desk/machine/model/address.dart";
import "package:desk/machine/model/machine.dart";
import "package:desk/machine/store/background.dart";
import "package:desk/machine/store/remote.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

final machineChosen = Event<String>(debugLabel: "machineChosen");
final appearanceMirrored = Event<Appearance>(debugLabel: "appearanceMirrored");

final machineAddresses = Store<IMap<String, String>>.accum(
  (_) => const MachineFile().read(),
  debugLabel: "machineAddresses",
);

/// Every deskd desk connects to: this Mac's first, then the others, each in
/// a root scope of its own, so no store of one machine is shared with
/// another. The look is the app's: each machine's scope mirrors it and
/// hands a change back.
final machines = Store<IList<Machine>>.accum((ctx) {
  final remote = [
    for (final MapEntry(:key, :value) in machineAddresses(ctx).entries)
      if (value.address case final address? when key != Machine.thisMac)
        Remote(
          name: key,
          scope: address.open(
            name: key,
            look: appearance(ctx),
            cycle: () => appearanceCycled(ctx),
          ),
        ),
  ];
  ctx
    ..on(appearance, (look) async* {
      for (final machine in remote) {
        unawaited(machine.scope.fire(appearanceMirrored, look));
      }
    })
    ..on(ctx.dispose, (_) async* {
      for (final machine in remote) {
        machine.scope.dispose();
      }
    });
  return [const Machine.local(), ...remote].lock;
}, debugLabel: "machines");

final activeMachine = Store<String>.accum((ctx) {
  ctx.on(machineChosen, (name) async* {
    if (name != ctx.current) {
      // Only the active machine's window is on screen.
      for (final machine in machines(ctx)) {
        final shown = machine.name == name;
        unawaited(switch (machine) {
          Local() => machineShown(ctx, shown),
          Remote(:final scope) => scope.fire(machineShown, shown),
        });
      }
      yield name;
    }
  });
  return Machine.thisMac;
}, debugLabel: "activeMachine");

extension on Address {
  Scope open({
    required String name,
    required Appearance look,
    required Future<void> Function() cycle,
  }) {
    final scope = Scope(
      overrides: {
        desk.overrideWith(Desk.at(host, port)),
        remoteMachine.overrideWith(Store.accum((_) => name)),
        // Another machine is off screen until it is chosen.
        onScreen.overrideWith(
          Store<bool>.accum((ctx) {
            ctx.on(machineShown, (shown) async* {
              yield shown;
            });
            return false;
          }, debugLabel: "onScreen of $name"),
        ),
        appearance.overrideWith(
          Store<Appearance>.accum((ctx) {
            ctx
              ..on(appearanceMirrored, (next) async* {
                yield next;
              })
              ..on(appearanceCycled, (_) async* {
                await cycle();
              });
            return look;
          }, debugLabel: "appearance of $host"),
        ),
      },
    );
    return scope
      ..read(appearance)
      ..read(onScreen)
      ..read(askingFolder)
      ..wake(here: false)
      ..read(link);
  }
}
