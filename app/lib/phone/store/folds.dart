import "dart:async";
import "dart:convert";
import "dart:io";

import "package:caffeine/caffeine.dart";
import "package:desk/phone/model/folders.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

/// A project folder on the phone was opened or closed, by its key
/// `machine/project`.
final foldToggled = Event<String>(debugLabel: "foldToggled");

final _foldsRead = Event<void>(debugLabel: "foldsRead");

/// Where the phone keeps which project folders are closed.
abstract interface class FoldShelf {
  Future<ISet<String>?> read();
  Future<void> write(ISet<String> folded);
}

/// The closed folders in a file of the app's own, kept across launches.
final class FileFoldShelf implements FoldShelf {
  const FileFoldShelf();

  Future<File> get _file async =>
      File("${(await Folders.files).path}/folds.json");

  @override
  Future<ISet<String>?> read() async {
    try {
      final decoded = jsonDecode(await (await _file).readAsString());
      return decoded is List ? decoded.whereType<String>().toISet() : null;
    } on FileSystemException {
      return null;
    } on FormatException {
      return null;
    } on Exception {
      // No folder on this platform (tests): every folder starts open.
      return null;
    }
  }

  @override
  Future<void> write(ISet<String> folded) async =>
      (await _file).writeAsString(jsonEncode(folded.toList()));
}

final foldShelf = Store<FoldShelf>.accum(
  (_) => const FileFoldShelf(),
  debugLabel: "foldShelf",
);

/// The project folders the owner closed on the phone, as `machine/project`
/// keys; every other folder is open.
final folded = Store<ISet<String>>.accum((ctx) {
  final shelf = foldShelf(ctx);
  ctx
    ..on(_foldsRead, (_) async* {
      if (await shelf.read() case final saved?) {
        yield saved;
      }
    })
    ..on(foldToggled, (key) async* {
      final next = ctx.current.contains(key)
          ? ctx.current.remove(key)
          : ctx.current.add(key);
      yield next;
      try {
        await shelf.write(next);
      } on Exception {
        // Kept for this run; the next launch opens it again.
      }
    });
  unawaited(_foldsRead(ctx));
  return const ISetConst<String>({});
}, debugLabel: "folded");
