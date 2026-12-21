import "dart:io";

import "package:flutter/services.dart";

/// The app's own folders on the phone, as Android names them: one kept
/// across launches, one the system may clear.
final class Folders {
  const Folders._();

  static const _channel = MethodChannel("desk/install");

  static Future<Directory> get files => _named("files");

  static Future<Directory> get cache => _named("cache");

  static Future<Directory> _named(String which) async {
    final path = await _channel.invokeMethod<String>(which);
    if (path == null) {
      throw const FileSystemException("Android named no folder");
    }
    return Directory(path);
  }
}
