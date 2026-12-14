import "dart:async";
import "dart:ui" as ui;

import "package:desk/gen/desk/v1/claude.pb.dart" as pb;
import "package:flutter/foundation.dart";
import "package:flutter/painting.dart";

@immutable
final class KeptImage extends ImageProvider<KeptImage> {
  const KeptImage({required this.imageKey, required this.read});

  final String imageKey;
  final Future<Uint8List> Function(String key) read;

  @override
  Future<KeptImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(KeptImage key, ImageDecoderCallback decode) =>
      MultiFrameImageStreamCompleter(codec: _codec(decode), scale: 1);

  Future<ui.Codec> _codec(ImageDecoderCallback decode) async =>
      decode(await ui.ImmutableBuffer.fromUint8List(await read(imageKey)));

  @override
  bool operator ==(Object other) =>
      other is KeptImage && other.imageKey == imageKey;

  @override
  int get hashCode => imageKey.hashCode;
}

extension ImageBytes on pb.Image {
  Uint8List get bytes {
    final data = this.data;
    return data is Uint8List ? data : Uint8List.fromList(data);
  }
}
