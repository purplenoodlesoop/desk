import "dart:io";

import "package:desk/update/model/presence.dart";

class Bundle {
  const Bundle(this.app);

  factory Bundle.current() =>
      Bundle(File(Platform.resolvedExecutable).parent.parent.parent.path);

  final String app;

  static const every = Duration(seconds: 30);

  String get _plist => "$app/Contents/Info.plist";

  List<String> get _versionArgs => [
    "-extract",
    "CFBundleVersion",
    "raw",
    _plist,
  ];

  /// The bundle's build number, or empty when it can't be read: no
  /// `plutil` (not macOS) or no bundle around the executable (tests).
  String versionNow() {
    try {
      return _read(Process.runSync(_plutil, _versionArgs));
    } on ProcessException {
      return "";
    }
  }

  Future<String> version() async {
    try {
      return _read(await Process.run(_plutil, _versionArgs));
    } on ProcessException {
      return "";
    }
  }

  static const _plutil = "/usr/bin/plutil";

  static String _read(ProcessResult result) =>
      result.exitCode == 0 ? "${result.stdout}".trim() : "";

  /// Starts the installed desk in this one's place: in front when it is, else
  /// behind whatever is, and in full screen when it was.
  Future<Never> relaunch(Presence? presence) async {
    await Process.start("/bin/sh", [
      "-c",
      r'sleep 1; exec /usr/bin/open "$@"',
      "desk",
      if (!(presence?.active ?? true)) "-g",
      "-a",
      app,
      if (presence?.fullScreen ?? false) ...["--args", fullScreenArg],
    ], mode: ProcessStartMode.detached);
    exit(0);
  }

  /// Read by the window as it opens (MainFlutterWindow.swift).
  static const fullScreenArg = "--full-screen";
}
