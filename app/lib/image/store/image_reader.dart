import "dart:typed_data";

import "package:caffeine/caffeine.dart";
import "package:desk/gen/desk/v1/claude.pb.dart" as pb;
import "package:desk/image/model/kept_image.dart";
import "package:desk/link/store/desk.dart";

typedef ImageReader = Future<Uint8List> Function(String key);

/// Reads a kept image's bytes from the machine the tab is on. An accum store,
/// not a derived one: a derived store reading `desk`, which every other
/// machine's scope overrides, fails there (caffeine looks the dependency up
/// under the store it overrides), and every message of a tab on another
/// machine failed to draw with it.
final imageReader = Store<ImageReader>.accum((ctx) {
  final client = desk(ctx);
  return (key) async =>
      (await client.claude.readImage(pb.ReadImageRequest(key: key)))
          .image
          .bytes;
}, debugLabel: "imageReader");
