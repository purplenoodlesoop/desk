import "dart:io";

import "package:flutter/services.dart";

/// The app's own folder on the phone, as Android names it, which is kept
/// across launches.
final class Folders {
  const Folders._();

  static const _channel = MethodChannel("desk/phone");

  static Future<Directory> get files async {
    final path = await _channel.invokeMethod<String>("files");
    if (path == null) {
      throw const FileSystemException("Android named no folder");
    }
    return Directory(path);
  }
}
