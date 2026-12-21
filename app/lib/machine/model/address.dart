import "dart:convert";
import "dart:io";

import "package:fast_immutable_collections/fast_immutable_collections.dart";

typedef Address = ({String host, int port});

extension Addresses on String {
  Address? get address {
    final uri = Uri.tryParse("//$this");
    if (uri == null || uri.host.isEmpty || !uri.hasPort) {
      return null;
    }
    return (host: uri.host, port: uri.port);
  }
}

/// The other machines' deskd, by name, from `machines.json` in desk's
/// config directory.
final class MachineFile {
  const MachineFile();

  File get file {
    final env = Platform.environment;
    final config = env["XDG_CONFIG_HOME"];
    final base = config == null || config.isEmpty
        ? "${env["HOME"]}/.config"
        : config;
    return File("$base/desk/machines.json");
  }

  IMap<String, String> read() {
    try {
      final decoded = jsonDecode(file.readAsStringSync());
      return decoded is Map<String, Object?>
          ? IMap({
              for (final MapEntry(:key, :value) in decoded.entries)
                if (value is String) key: value,
            })
          : const IMapConst({});
    } on FileSystemException {
      return const IMapConst({});
    } on FormatException {
      return const IMapConst({});
    }
  }
}
