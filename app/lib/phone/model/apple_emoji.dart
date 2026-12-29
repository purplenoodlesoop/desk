import "dart:io";

import "package:desk/app/emoji.dart";
import "package:flutter/services.dart";

/// The Mac's own Apple Color Emoji on the phone. It never ships in the app:
/// a Mac's deskd serves its copy to its peers (`/emoji/apple.ttf` on its
/// HTTP/1.1 port), the phone fetches it once, in the background and resumably,
/// keeps it in its own files and loads it as [appleEmoji]. Until then, and
/// where no Mac answers, text falls back to the system's emoji.
final class AppleEmoji {
  const AppleEmoji._();

  static const path = "/emoji/apple.ttf";
  static const _name = "apple-emoji.ttf";

  static File keptIn(Directory files) => File("${files.path}/$_name");

  static Future<void> load(File kept) => (FontLoader(
    appleEmoji,
  )..addFont(kept.readAsBytes().then(ByteData.sublistView))).load();

  /// Fetches the copy from the Mac at [address] into [into], carrying on a
  /// download an earlier try left half done. True once [into] is whole.
  static Future<bool> fetch(String address, File into) async {
    final (host, port) = switch (address.split(":")) {
      [final host, final port] when int.tryParse(port) != null => (
        host,
        int.parse(port) + 1,
      ),
      _ => (address, 7741),
    };
    final part = File("${into.path}.part");
    final have = part.existsSync() ? part.lengthSync() : 0;
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10);
    try {
      final request = await client.getUrl(
        Uri(scheme: "http", host: host, port: port, path: path),
      );
      if (have > 0) {
        request.headers.set(HttpHeaders.rangeHeader, "bytes=$have-");
      }
      final response = await request.close();
      switch (response.statusCode) {
        case HttpStatus.ok || HttpStatus.partialContent:
          final resumed = response.statusCode == HttpStatus.partialContent;
          final total = resumed
              ? int.tryParse(
                  response.headers
                          .value(HttpHeaders.contentRangeHeader)
                          ?.split("/")
                          .last ??
                      "",
                )
              : response.contentLength;
          await response.pipe(
            part.openWrite(mode: resumed ? FileMode.append : FileMode.write),
          );
          if (total != null && total > 0 && await part.length() != total) {
            return false;
          }
          await part.rename(into.path);
          return true;
        case HttpStatus.requestedRangeNotSatisfiable:
          await response.drain<void>();
          await part.delete();
          return false;
        default:
          await response.drain<void>();
          return false;
      }
    } on IOException {
      return false;
    } finally {
      client.close(force: true);
    }
  }
}
