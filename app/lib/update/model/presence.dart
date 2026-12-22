import "package:flutter/services.dart";
import "package:freezed_annotation/freezed_annotation.dart";

part "presence.freezed.dart";

/// Whether the owner is at the Mac, and how desk's window stands.
@freezed
abstract class Presence with _$Presence {
  const factory Presence({
    /// Since the last key, click or movement in any app.
    required Duration idle,

    /// The screen is locked.
    required bool locked,

    /// desk is the app in front.
    required bool active,
    required bool fullScreen,
  }) = _Presence;

  const Presence._();

  static const _channel = MethodChannel("desk/presence");

  static const _awayAfter = Duration(minutes: 10);

  /// Null where nothing can say, as on a phone or in a test.
  static Future<Presence?> now() async {
    try {
      final said = await _channel.invokeMapMethod<String, Object?>("now");
      return switch (said) {
        {
          "idle": final double idle,
          "locked": final bool locked,
          "active": final bool active,
          "fullScreen": final bool fullScreen,
        } =>
          Presence(
            idle: Duration(seconds: idle.isFinite ? idle.round() : 0),
            locked: locked,
            active: active,
            fullScreen: fullScreen,
          ),
        _ => null,
      };
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  bool get away => locked || idle >= _awayAfter;

  /// Whether desk may be replaced unseen: nobody is at the Mac, and coming
  /// back leaves them where they were. A full-screen desk behind another app
  /// would take the screen from it as it opens, so that one waits.
  bool get unseen => away && (active || !fullScreen);
}
