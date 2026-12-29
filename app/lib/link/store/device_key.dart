import "dart:io";

import "package:caffeine/caffeine.dart";
import "package:desk/link/model/device_key.dart";

/// The secret of this device, which the app's own scope reads from a file.
/// Without one no key is sent.
final deviceKey = Store<Future<DeviceKey?>>.accum((_) => Future.value());

/// That in `device.key`, made when there is none, in a folder that this
/// account or app alone can enter.
Store<Future<DeviceKey?>> deviceKeyIn(Future<Directory> Function() folder) =>
    Store<Future<DeviceKey?>>.accum((_) => _read(folder));

Future<DeviceKey?> _read(Future<Directory> Function() folder) async {
  try {
    final file = File("${(await folder()).path}/device.key");
    if (!file.existsSync()) {
      try {
        // deskd on the same Mac may be making it too: whoever is first does.
        await file.create(recursive: true, exclusive: true);
        await file.writeAsString("${DeviceKey.random().text}\n", flush: true);
      } on FileSystemException {
        if (!file.existsSync()) {
          rethrow;
        }
      }
    }
    return DeviceKey.parse(await file.readAsString());
  } on FileSystemException {
    return null;
  }
}
