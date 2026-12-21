import "dart:convert";

import "package:fast_immutable_collections/fast_immutable_collections.dart";

/// The machines the phone connects to, by name, as `host:port` on island,
/// until the owner changes them.
const defaultMachines = IMapConst<String, String>({
  "Mac": "10.66.0.22:7740",
  "forge": "10.66.0.2:7740",
  "work Mac": "10.66.0.41:7740",
});

/// The saved list, or null when [text] is not one: a JSON object of names
/// to addresses, anything else in it left out.
IMap<String, String>? machinesFromJson(String text) {
  try {
    final decoded = jsonDecode(text);
    return decoded is Map<String, Object?>
        ? IMap({
            for (final MapEntry(:key, :value) in decoded.entries)
              if (value is String) key: value,
          })
        : null;
  } on FormatException {
    return null;
  }
}

String machinesToJson(IMap<String, String> machines) =>
    jsonEncode(machines.unlock);
