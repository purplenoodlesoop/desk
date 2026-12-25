import "dart:io";

import "package:desk/gen/desk/v1/claude.pb.dart";

/// A file read in pieces for another machine: its name first, then its bytes,
/// each piece small enough that a large file never fills the memory.
extension Outgoing on File {
  String get name => uri.pathSegments.lastWhere((part) => part.isNotEmpty);

  Stream<SaveFileRequest> pieces({void Function(double part)? sent}) async* {
    final size = await length();
    yield SaveFileRequest(name: name);
    var done = 0;
    await for (final bytes in openRead()) {
      yield SaveFileRequest(data: bytes);
      done += bytes.length;
      sent?.call(size == 0 ? 1 : done / size);
    }
  }
}
