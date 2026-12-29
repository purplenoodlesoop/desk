import "dart:convert";
import "dart:io";
import "dart:typed_data";

import "package:desk/phone/model/folders.dart";
import "package:desk/phone/model/phone_notices.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter/services.dart";
import "package:molt/molt.dart";

/// Android takes the notifications of an app away as it replaces it. Those
/// that the owner has not looked at yet are written down before, for the next
/// desk to show again.
final class StandingNotices {
  const StandingNotices();

  Future<File> get _file async =>
      File("${(await Folders.files).path}/standing.json");

  Future<void> keep() async {
    try {
      final standing = await PhoneNotices.instance.standing();
      await (await _file).writeAsString(
        jsonEncode([
          for (final (:id, :title, :body) in standing)
            {"id": id, "title": title, "body": body},
        ]),
        flush: true,
      );
    } on Exception {
      // The update matters more.
    }
  }

  Future<void> forget() async {
    try {
      await (await _file).delete();
    } on FileSystemException {
      // There was none.
    }
  }

  /// What stood when desk was replaced, once: nothing unless it just was.
  Future<IList<Notice>> take() async {
    try {
      final kept = jsonDecode(await (await _file).readAsString());
      await forget();
      return [
        if (kept is List)
          for (final each in kept)
            if (each case {
              "id": final int id,
              "title": final String title,
              "body": final String body,
            })
              (id: id, title: title, body: body),
      ].lock;
    } on Exception {
      return const IListConst([]);
    }
  }
}

/// Writes down what stands before desk is replaced.
class KeepingInstaller extends Installer {
  const KeepingInstaller([this._standing = const StandingNotices()]);

  final StandingNotices _standing;

  @override
  Future<bool> install(Uint8List document, File file) =>
      _keeping(() => super.install(document, file));

  @override
  Future<bool> installSilently(Uint8List document, File file) =>
      _keeping(() => super.installSilently(document, file));

  Future<bool> _keeping(Future<bool> Function() install) async {
    var isReplaced = false;
    try {
      await _standing.keep();
      return isReplaced = await install();
    } finally {
      if (!isReplaced) {
        await _standing.forget();
      }
    }
  }
}
