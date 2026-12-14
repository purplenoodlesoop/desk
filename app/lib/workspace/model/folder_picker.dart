import "package:flutter/services.dart";

class FolderPicker {
  const FolderPicker();

  static const _channel = MethodChannel("desk/folder");

  Future<String?> pick() => _channel.invokeMethod<String>("pick");
}
