import "dart:convert";
import "dart:io";

import "package:desk/link/store/desk.dart";
import "package:desk/phone/model/folders.dart";

/// Which news the system's notifications have told already, across launches
/// and for all machines, since each is told once.
class ToldNews {
  ToldNews(this._folder);

  static final instance = ToldNews(
    () async => Platform.isAndroid ? await Folders.files : Directory(Desk.home),
  );

  /// More than ever stand at once; older ones never come back.
  static const _most = 200;

  final Future<Directory> Function() _folder;
  Future<Set<String>>? _told;

  /// Whether it was not told before, which it is from now on.
  Future<bool> claim(String id) async {
    final told = await (_told ??= _read());
    if (!told.add(id)) {
      return false;
    }
    try {
      final last = told.skip(told.length > _most ? told.length - _most : 0);
      await (await _file).writeAsString(jsonEncode(last.toList()));
    } on Exception {
      // Kept for this run; the next launch may tell it once more.
    }
    return true;
  }

  Future<File> get _file async =>
      File("${(await _folder()).path}/told-news.json");

  Future<Set<String>> _read() async {
    try {
      final decoded = jsonDecode(await (await _file).readAsString());
      return {if (decoded is List) ...decoded.whereType<String>()};
    } on Exception {
      return {};
    }
  }
}
