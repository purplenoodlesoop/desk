import "dart:async";
import "dart:io";

import "package:caffeine/caffeine.dart";
import "package:desk/phone/model/folders.dart";
import "package:desk/phone/model/machine_list.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter/services.dart";

/// The owner saved a new list of machines.
final machinesSaved = Event<IMap<String, String>>(debugLabel: "machinesSaved");

final _shelfRead = Event<void>(debugLabel: "shelfRead");

/// Where the phone keeps its list of machines.
abstract interface class MachineShelf {
  Future<IMap<String, String>?> read();
  Future<void> write(IMap<String, String> machines);
}

/// The list in a file of the app's own.
final class FileShelf implements MachineShelf {
  const FileShelf();

  Future<File> get _file async =>
      File("${(await Folders.files).path}/machines.json");

  @override
  Future<IMap<String, String>?> read() async {
    try {
      return machinesFromJson(await (await _file).readAsString());
    } on FileSystemException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<void> write(IMap<String, String> machines) async =>
      (await _file).writeAsString(machinesToJson(machines));
}

final machineShelf = Store<MachineShelf>.accum(
  (_) => const FileShelf(),
  debugLabel: "machineShelf",
);

/// The phone's machines: the saved list once read, the defaults until then
/// and when none was saved.
Store<IMap<String, String>> phoneMachines() =>
    Store<IMap<String, String>>.accum((ctx) {
      final shelf = machineShelf(ctx);
      ctx
        ..on(_shelfRead, (_) async* {
          if (await shelf.read() case final saved?) {
            yield saved;
          }
        })
        ..on(machinesSaved, (machines) async* {
          yield machines;
          await shelf.write(machines);
        });
      unawaited(_shelfRead(ctx));
      return defaultMachines;
    }, debugLabel: "phoneMachines");
