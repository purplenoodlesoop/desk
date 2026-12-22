import "dart:async";

import "package:caffeine/caffeine.dart";
import "package:desk/app/appearance.dart";
import "package:desk/attention/store/report.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/link/store/desk.dart";
import "package:desk/link/store/link.dart";
import "package:desk/machine/model/address.dart";
import "package:desk/machine/model/machine.dart";
import "package:desk/machine/store/background.dart";
import "package:desk/machine/store/remote.dart";
import "package:desk/machine/store/screen.dart";
import "package:desk/phone/store/seen.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

final appearanceMirrored = Event<Appearance>(debugLabel: "appearanceMirrored");

final machineAddresses = Store<IMap<String, String>>.accum(
  (_) => const MachineFile().read(),
  debugLabel: "machineAddresses",
);

/// Whether the app runs beside a deskd of its own, as on a Mac. The phone
/// has none: every machine is remote, and no window of its own is kept.
final localMachine = Store<bool>.accum((_) => true, debugLabel: "localMachine");

Future<void> _nowhere<T>(Event<T> event, T value) => Future.value();

/// Every deskd desk connects to: this Mac's first, then the others, each in
/// a root scope of its own, so no store of one machine is shared with
/// another. The look is the app's: each machine's scope mirrors it and
/// hands a change back.
final machines = Store<IList<Machine>>.accum((ctx) {
  final local = localMachine(ctx);
  final remote = [
    for (final MapEntry(:key, :value) in machineAddresses(ctx).entries)
      if (value.address case final address?
          when !local || key != Machine.thisMac)
        Remote(
          name: key,
          scope: address.open(
            name: key,
            look: appearance(ctx),
            cycle: () => appearanceCycled(ctx),
            here: local ? ctx.fire : _nowhere,
            reportsView: local,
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
  return [if (local) const Machine.local(), ...remote].lock;
}, debugLabel: "machines");

extension on Address {
  Scope open({
    required String name,
    required Appearance look,
    required Future<void> Function() cycle,
    required Future<void> Function<T>(Event<T> event, T value) here,
    required bool reportsView,
  }) {
    final scope = Scope(
      overrides: {
        // What a window shows is told by the window; the phone has none, and
        // says which tab is read there instead (phoneSeen).
        if (!reportsView)
          viewReport.overrideWith(Store.accum((_) => ReportViewRequest())),
        desk.overrideWith(Desk.at(host, port)),
        remoteMachine.overrideWith(Store.accum((_) => name)),
        screen.overrideWith(
          Store.accum((_) => Screen.remote(machine: name, toWindow: here)),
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
