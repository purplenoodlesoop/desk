import "dart:convert";
import "dart:io";

import "package:desk/phone/model/folders.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

/// Which tabs of each machine need the owner, as far as they were told. It
/// outlives the service, so that what begins to wait while an update goes in is
/// told by the next one.
class WaitingShelf {
  WaitingShelf(this._folder);

  static final instance = WaitingShelf(() => Folders.files);

  final Future<Directory> Function() _folder;
  final _tabs = <String, ISet<String>>{};
  Future<void> _written = Future.value();

  Future<File> get _file async =>
      File("${(await _folder()).path}/waiting.json");

  /// Takes up what the service before this one knew.
  Future<void> read() async {
    try {
      final decoded = jsonDecode(await (await _file).readAsString());
      if (decoded is Map<String, Object?>) {
        _tabs.addAll({
          for (final MapEntry(:key, :value) in decoded.entries)
            if (value is List) key: value.whereType<String>().toISet(),
        });
      }
    } on Exception {
      // Then what waits now is where it begins.
    }
  }

  /// All of them, on every machine.
  Iterable<({String machine, String tab})> get all => [
    for (final MapEntry(:key, :value) in _tabs.entries)
      for (final tab in value) (machine: key, tab: tab),
  ];

  ISet<String>? of(String machine) => _tabs[machine];

  Future<void> keep(String machine, ISet<String> tabs) {
    _tabs[machine] = tabs;
    return _written = _written.then((_) => _write());
  }

  Future<void> _write() async {
    try {
      final file = await _file;
      // Whole or not at all: an update may end desk in the middle of it.
      final next = File("${file.path}.next");
      await next.writeAsString(
        jsonEncode({
          for (final MapEntry(:key, :value) in _tabs.entries)
            key: value.toList(),
        }),
        flush: true,
      );
      await next.rename(file.path);
    } on Exception {
      // Kept for this run.
    }
  }
}
