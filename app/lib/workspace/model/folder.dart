import "dart:io";

extension Folder on String {
  String get abbreviated {
    final home = Platform.environment["HOME"] ?? "";
    final tilde = home.isNotEmpty && startsWith(home)
        ? "~${substring(home.length)}"
        : this;
    final parts = tilde.split("/");
    return parts.length <= 4
        ? tilde
        : [parts.first, "…", ...parts.sublist(parts.length - 2)].join("/");
  }
}
