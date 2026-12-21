import "package:caffeine/caffeine.dart";
import "package:desk/app/appearance.dart";
import "package:desk/machine/store/machines.dart";
import "package:desk/phone/store/machine_list.dart";

/// What the phone's app scope says differently from a Mac's: no deskd of
/// its own, the machines from its own list, and the system's look.
Set<StoreOverride> get phoneOverrides => {
  localMachine.overrideWith(Store.accum((_) => false)),
  machineAddresses.overrideWith(phoneMachines()),
  appearance.overrideWith(Store.accum((_) => Appearance.system)),
};
