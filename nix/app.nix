# The contract and the app.
{
  proto,
  flutter,
  release,
  parts,
  pkgs,
  inputs,
  ...
}:
{
  contract = proto { src = ../proto; };

  app = flutter {
    src = ../app;
    targets = [ "android" ];
    messages = parts.contract;

    # The Mac's app compiles the terminal engine from Ghostty's source (nix/macos.nix). A phone gets the
    # one that the package's authors built, whose hash the package has and its hook compares. The tests
    # of the logic never load it.
    patches.libghostty = ''
      substituteInPlace hook/build.dart --replace-fail \
        'if (!input.config.buildCodeAssets) return;' \
        'if (!input.config.buildCodeAssets || input.config.code.targetOS != OS.android) return;'
      substituteInPlace lib/src/hook/library_provider.dart --replace-fail \
        "if (source == 'compile') {" \
        "if (source == 'compile' && input.config.code.targetOS != OS.android) {"
    '';
    files.".dart_tool/hooks_runner/shared/libghostty/build/prebuilt-libghostty-v0.0.13/libghostty-aarch64-linux-android.so" =
      pkgs.fetchurl {
        url = "https://github.com/elias8/libghostty/releases/download/libghostty-v0.0.13/libghostty-aarch64-linux-android.so";
        sha256 = "ea0b66b35cb220b0b5a0d93298f9e7bbf999dc0b415698564930c3f53c52edd5";
      };
  };

  # The app looks here for a newer build, by the number in the file's name.
  android = release {
    files."desk-${toString (inputs.self.lastModified or 0)}.apk" = parts.app.apk;
  };
}
