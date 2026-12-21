import "dart:async";
import "dart:convert";
import "dart:io";

import "package:caffeine/caffeine.dart";
import "package:desk/phone/model/folders.dart";
import "package:desk/phone/model/phone_update.dart";
import "package:flutter/services.dart";

/// The build this app is: its version code, the commit time the APK was
/// built from (0 where the platform does not say, which every release is
/// newer than).
Future<int> _thisBuild() async {
  try {
    return await _installer.invokeMethod<int>("build") ?? 0;
  } on PlatformException {
    return 0;
  } on MissingPluginException {
    return 0;
  }
}

const _latest =
    "https://api.github.com/repos/purplenoodlesoop/desk/releases/tags/android";
const _every = Duration(minutes: 30);
const _installer = MethodChannel("desk/install");

/// The owner asked to install the newer release.
final updateWanted = Event<void>(debugLabel: "updateWanted");
final _checked = Event<void>(debugLabel: "updateChecked");

/// Whether a newer desk is out, checked now and every half hour, and its
/// download and install when the owner asks for it.
final phoneUpdate = Store<PhoneUpdate>.accum((ctx) {
  ctx
    ..on(_checked, (_) async* {
      final running = await _thisBuild();
      if (await _fetch(Uri.parse(_latest)) case final text?) {
        if (releaseOf(text) case final release?
            when release.build > running && ctx.current is! Fetching) {
          yield PhoneUpdate.available(release: release);
        }
      }
      await Future<void>.delayed(_every);
      unawaited(_checked(ctx));
    }, concurrency: Concurrency.restart)
    ..on(updateWanted, (_) async* {
      final release = switch (ctx.current) {
        Available(:final release) => release,
        Failed() || Current() || Fetching() => null,
      };
      if (release == null) {
        return;
      }
      yield PhoneUpdate.fetching(release: release);
      try {
        final apk = await _download(release);
        await _installer.invokeMethod<void>("install", apk.path);
        yield PhoneUpdate.available(release: release);
      } on Object catch (error) {
        yield PhoneUpdate.failed(reason: "$error");
      }
    }, concurrency: Concurrency.drop);
  unawaited(_checked(ctx));
  return const PhoneUpdate.current();
}, debugLabel: "phoneUpdate");

Future<String?> _fetch(Uri uri) async {
  final client = HttpClient();
  try {
    final request = await client.getUrl(uri);
    request.headers.set(
      HttpHeaders.acceptHeader,
      "application/vnd.github+json",
    );
    final response = await request.close();
    if (response.statusCode != HttpStatus.ok) {
      return null;
    }
    return await response.transform(utf8.decoder).join();
  } on IOException {
    return null;
  } finally {
    client.close();
  }
}

/// The release's APK in the app's cache, where the installer may read it.
Future<File> _download(Release release) async {
  final directory = Directory("${(await Folders.cache).path}/updates");
  await directory.create(recursive: true);
  final apk = File("${directory.path}/desk-${release.build}.apk");
  final client = HttpClient();
  try {
    final response = await (await client.getUrl(Uri.parse(release.url)))
        .close();
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException("download failed (${response.statusCode})");
    }
    await response.pipe(apk.openWrite());
    return apk;
  } finally {
    client.close();
  }
}
