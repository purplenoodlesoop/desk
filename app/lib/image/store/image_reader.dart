import "dart:typed_data";

import "package:caffeine/caffeine.dart";
import "package:desk/gen/desk/v1/claude.pb.dart" as pb;
import "package:desk/image/model/kept_image.dart";
import "package:desk/link/store/desk.dart";

typedef ImageReader = Future<Uint8List> Function(String key);

final imageReader = Store<ImageReader>.derive((source) {
  final client = desk(source);
  return (key) async =>
      (await client.claude.readImage(pb.ReadImageRequest(key: key)))
          .image
          .bytes;
}, debugLabel: "imageReader");
