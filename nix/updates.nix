# Which service tells desk of its updates, where their files are, and the package that installs them. The
# digest of the keys that sign them is in the app itself, in Info.plist and in AndroidManifest.xml.
{ pkgs, inputs, ... }:
rec {
  push = "https://updates.yakov.codes";
  line = "${push}/listen/org.purplenoodlesoop.desk";

  # Not the release `android`: whenever the CI publishes there, it removes every file that is not its own.
  files = "https://github.com/purplenoodlesoop/desk/releases/download/updates";

  molt = pkgs.runCommandLocal "molt-package" { } ''
    mkdir "$out"
    cd ${inputs.molt}
    cp -r pubspec.yaml LICENSE lib bin android macos "$out"
  '';
}
