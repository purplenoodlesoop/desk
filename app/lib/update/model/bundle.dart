import "dart:io";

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

  String versionNow() {
    final result = Process.runSync("/usr/bin/plutil", _versionArgs);
    return result.exitCode == 0 ? "${result.stdout}".trim() : "";
  }

  Future<String> version() async {
    final result = await Process.run("/usr/bin/plutil", _versionArgs);
    return result.exitCode == 0 ? "${result.stdout}".trim() : "";
  }

  Future<Never> relaunch() async {
    await Process.start("/bin/sh", [
      "-c",
      r'sleep 1; /usr/bin/open "$0"',
      app,
    ], mode: ProcessStartMode.detached);
    exit(0);
  }
}
