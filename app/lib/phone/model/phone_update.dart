import "dart:convert";

import "package:freezed_annotation/freezed_annotation.dart";

part "phone_update.freezed.dart";

/// The newest desk for Android: its build, the commit time it was built at,
/// and where its APK is.
typedef Release = ({int build, String url});

/// Where the phone stands against the newest release.
@freezed
sealed class PhoneUpdate with _$PhoneUpdate {
  const factory PhoneUpdate.current() = Current;
  const factory PhoneUpdate.available({required Release release}) = Available;
  const factory PhoneUpdate.fetching({required Release release}) = Fetching;
  const factory PhoneUpdate.failed({required String reason}) = Failed;
}

/// The APK in a GitHub release as the API describes it: the asset named
/// `desk-<build>.apk`, the newest when there are several.
Release? releaseOf(String text) {
  final Object? decoded;
  try {
    decoded = jsonDecode(text);
  } on FormatException {
    return null;
  }
  if (decoded is! Map<String, Object?>) {
    return null;
  }
  final assets = decoded["assets"];
  final found = [
    if (assets is List<Object?>)
      for (final asset in assets)
        if (asset case {
          "name": final String name,
          "browser_download_url": final String url,
        })
          if (_build.firstMatch(name)?.group(1) case final digits?)
            (build: int.parse(digits), url: url),
  ]..sort((a, b) => b.build.compareTo(a.build));
  return found.firstOrNull;
}

final _build = RegExp(r"^desk-(\d+)\.apk$");
