import "package:flutter/services.dart";

/// Where the window and the service that watches the machines meet: each runs
/// Dart of its own, and Android's side carries word from one to the other.
class WatchHost {
  const WatchHost();

  static const _channel = MethodChannel("desk/phone");

  /// From the window: the owner has desk in front of them, so the machines are
  /// watched from now on, and the list of them may be another.
  Future<void> watch() => _channel.invokeMethod<void>("watch");

  /// From the window: whether something goes on in it that an update must not
  /// cut off.
  Future<void> hold({required bool isHeld}) =>
      _channel.invokeMethod<void>("hold", isHeld);

  /// From the service: whether the owner opened desk just now, or Android
  /// started it again by itself, and what the window last said to [hold].
  Future<({bool opened, bool held})> begun() async {
    final said = await _channel.invokeMapMethod<String, bool>("begun");
    return (opened: said?["opened"] ?? false, held: said?["held"] ?? false);
  }

  /// In the service, for as long as it runs.
  void hear({
    required void Function() opened,
    required void Function({required bool isHeld}) held,
  }) => _channel.setMethodCallHandler((call) async {
    switch (call.method) {
      case "opened":
        opened();
      case "held":
        held(isHeld: call.arguments == true);
    }
  });
}
