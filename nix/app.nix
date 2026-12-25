{
  pkgs,
  lib,
  config,
  ...
}:
let
  inherit (lib.fileset)
    difference
    maybeMissing
    toSource
    unions
    ;

  # The app's own tree, without what a local build or `nix run .#codegen`
  # leaves in it: the flake sees only tracked files, but a `path:` build sees
  # everything.
  appTree = toSource {
    root = ../app;
    fileset = difference ../app (unions [
      (maybeMissing ../app/.dart_tool)
      (maybeMissing ../app/build)
      (maybeMissing ../app/lib/gen)
      (maybeMissing ../app/macos/Flutter/ephemeral)
      (maybeMissing ../app/.flutter-plugins-dependencies)
    ]);
  };

  # The contract's generated bindings are never committed, so the check puts
  # them where the app's own imports say they are.
  appSrc = pkgs.runCommandLocal "desk-app-src" { } ''
    cp -r ${appTree} "$out"
    chmod -R u+w "$out"
    mkdir -p "$out/lib/gen"
    cp -r ${config.flake.packages.proto-dart}/. "$out/lib/gen/"
  '';

  # The check never builds the app, so it needs no desktop target: the web
  # variant of nixpkgs' Flutter builder is the one that sets up the SDK and
  # the pub packages from the lockfile without pulling in GTK, and it
  # evaluates on Linux and macOS alike.
  app = pkgs.flutter.buildFlutterApplication {
    pname = "desk-app-check";
    version = "0.1.0";
    src = appSrc;
    targetFlutterPlatform = "web";

    # Converted ahead of time and committed: reading pubspec.lock here would
    # be import-from-derivation.
    pubspecLock = lib.importJSON ../app/pubspec.lock.json;

    nativeBuildInputs = [ pkgs.jq ];

    # `flutter test` runs every package's build hook, and libghostty's builds
    # the terminal library natively, which needs Zig and Ghostty's source and
    # is the Mac build's business, not the gate's. The pure-logic tests never
    # load it, so the check points the package at a copy without its hook.
    buildPhase = ''
      runHook preBuild

      dart format --output=none --set-exit-if-changed lib test tool
      dart analyze

      ghostty_root="$(jq --raw-output '.packages[] | select(.name == "libghostty") | .rootUri | sub("file://"; "")' .dart_tool/package_config.json)"
      cp -r "$ghostty_root" "$TMPDIR/libghostty"
      chmod -R u+w "$TMPDIR/libghostty"
      rm -rf "$TMPDIR/libghostty/hook"
      chmod u+w .dart_tool/package_config.json
      jq --arg root "file://$TMPDIR/libghostty" \
        '(.packages[] | select(.name == "libghostty") | .rootUri) |= $root' \
        .dart_tool/package_config.json > "$TMPDIR/package_config.json"
      cp "$TMPDIR/package_config.json" .dart_tool/package_config.json

      flutter test --no-pub --reporter expanded

      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      touch "$out"
      runHook postInstall
    '';
  };
in
{
  tasks = {
    pubspec-lock = {
      description = "Rewrite the app's lockfile and its JSON form, which the check reads";
      body = ''
        set -euo pipefail
        cd "$(${pkgs.git}/bin/git rev-parse --show-toplevel)/app"
        ${pkgs.flutter}/bin/flutter pub get
        ${pkgs.yq}/bin/yq . pubspec.lock > pubspec.lock.json
      '';
    };

    dart-codegen = {
      description = "Run the app's generators (freezed, auto_route), whose output is committed";
      body = ''
        set -euo pipefail
        cd "$(${pkgs.git}/bin/git rev-parse --show-toplevel)/app"
        ${pkgs.flutter}/bin/flutter pub get
        ${pkgs.flutter}/bin/flutter pub run build_runner build
      '';
    };
  };

  flake.output.checks = { inherit app; };
}
