import "package:flutter/services.dart";
import "package:freezed_annotation/freezed_annotation.dart";

part "presence.freezed.dart";

/// What the owner is doing at the Mac, and how desk's window stands.
@freezed
abstract class Presence with _$Presence {
  const factory Presence({
    /// desk is the app in front.
    required bool active,
    required bool fullScreen,

    /// A button of the mouse is held, in any app: something is being dragged.
    required bool dragging,

    /// An app is listening to the microphone: somebody dictates or calls.
    required bool listening,

    /// Since the last key, in any app.
    required Duration sinceKey,
  }) = _Presence;

  const Presence._();

  static const _channel = MethodChannel("desk/presence");
  static const _changes = EventChannel("desk/presence/changes");

  static const _typedWithin = Duration(seconds: 3);

  /// Null where nothing can say, as on a phone or in a test.
  static Future<Presence?> now() async {
    try {
      final said = await _channel.invokeMapMethod<String, Object?>("now");
      return switch (said) {
        {
          "active": final bool active,
          "fullScreen": final bool fullScreen,
          "dragging": final bool dragging,
          "listening": final bool listening,
          "sinceKey": final double sinceKey,
        } =>
          Presence(
            active: active,
            fullScreen: fullScreen,
            dragging: dragging,
            listening: listening,
            sinceKey: Duration(
              milliseconds: sinceKey.isFinite ? (sinceKey * 1000).round() : 0,
            ),
          ),
        _ => null,
      };
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  /// Says when a button of the mouse was let go or a microphone turned on or
  /// off, in any app, for as long as somebody listens. Of keys nothing says
  /// so without a permission: [typingFor] tells how long to wait.
  static Stream<void> changes() =>
      _changes.receiveBroadcastStream().handleError((Object _) {});

  /// The desk that opens next opens as this one stands.
  static Future<void> keep() => _channel.invokeMethod<void>("keep");

  bool get handsFree => !dragging && !listening && typingFor <= Duration.zero;

  /// How long the last key still counts as typing.
  Duration get typingFor => _typedWithin - sinceKey;

  /// Whether another desk may open unseen: a full-screen desk behind another
  /// app would take the screen from it.
  bool get unseen => active || !fullScreen;
}
