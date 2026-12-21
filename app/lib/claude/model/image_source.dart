import "package:flutter/services.dart";

/// Where the composer can take images from besides a paste or a drop: the
/// phone's photo picker. Left unset on a Mac, where there is no button.
final class ImageSource {
  const ImageSource._();

  static Future<List<String>> Function()? pick;

  /// The phone's photo picker, through desk's own channel.
  static void usePhonePicker() => pick = () async =>
      (await const MethodChannel("desk/install")
              .invokeListMethod<String>("pickImages"))
          ?.toList() ??
      const [];
}
