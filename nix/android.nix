{
  pkgs,
  lib,
  config,
  inputs,
  ...
}:
let
  # The Android SDK is unfree and licence-gated, and the licence is accepted
  # by the tree rather than by whoever builds: the same pinned nixpkgs,
  # imported once more saying so, is what lets `nix run .#android-apk` ask
  # nothing of them.
  androidPkgs = import inputs.nixpkgs {
    inherit (pkgs.stdenv.hostPlatform) system;
    config = {
      allowUnfree = true;
      android_sdk.accept_license = true;
    };
  };

  # What the pinned Flutter's `FlutterExtension` asks of an app: its
  # `ndkVersion` and `compileSdkVersion` (36). A plugin compiles against what
  # it asks for: pasteboard 34, flutter_local_notifications 37.0, which the
  # app then compiles against too.
  ndkVersion = "28.2.13676358";
  platformVersions = [
    "34"
    "36"
    "37.0"
  ];

  # The build tools the Android Gradle Plugin of `app/android/settings.gradle.kts`
  # reaches for; the SDK is read-only, so whatever it would download must be
  # here already.
  buildToolsVersions = [
    "35.0.0"
    "36.0.0"
  ];
  aapt2BuildTools = "36.0.0";

  androidSdk =
    (androidPkgs.androidenv.composeAndroidPackages {
      inherit platformVersions buildToolsVersions;
      includeNDK = true;
      ndkVersions = [ ndkVersion ];
      includeEmulator = false;
      includeSystemImages = false;
      includeCmake = false;
    }).androidsdk;

  sdk = "${androidSdk}/libexec/android-sdk";
  jdk = pkgs.jdk17;

  # Builds the APK from a copy of the app, so the Mac's build settings stay
  # as they are: there libghostty, the terminal engine, is compiled from
  # Ghostty's source with Zig; for Android the copy takes libghostty's own
  # release binary instead, which its build hook downloads and checks against
  # the SHA-256 the package pins.
  build = ''
    set -euo pipefail
    root="$(${pkgs.git}/bin/git rev-parse --show-toplevel)"
    cd "$root"

    # The contract's Dart bindings are never committed, so they are put
    # where the app's imports say they are before anything compiles them.
    ${lib.getExe config.flake.apps.codegen}

    cache="''${XDG_CACHE_HOME:-$HOME/.cache}/desk/android"
    copy="$cache/app"
    ${pkgs.coreutils}/bin/mkdir -p "$copy"
    ${pkgs.rsync}/bin/rsync --archive --delete \
      --exclude /build/ --exclude /.dart_tool/ \
      --exclude /android/.gradle/ --exclude /macos/Flutter/ephemeral/ \
      "$root/app/" "$copy/"
    ${pkgs.yq-go}/bin/yq --inplace 'del(.hooks.user_defines.libghostty.source)' "$copy/pubspec.yaml"

    export ANDROID_HOME='${sdk}'
    export ANDROID_SDK_ROOT="$ANDROID_HOME"
    export JAVA_HOME='${jdk}'
    export PUB_CACHE="''${PUB_CACHE:-$cache/pub-cache}"

    # Gradle's home, outside the tree: it holds the Gradle distribution and
    # the Maven dependencies this build resolves over the network, so that a
    # second run fetches neither again.
    GRADLE_USER_HOME="$cache/gradle"
    export GRADLE_USER_HOME
    ${pkgs.coreutils}/bin/mkdir -p "$GRADLE_USER_HOME"
    # aapt2 would otherwise come from Maven, as a binary built against
    # another distribution's loader; this one is the pinned build tools'.
    ${pkgs.coreutils}/bin/cat > "$GRADLE_USER_HOME/gradle.properties" <<EOF
    android.aapt2FromMavenOverride=$ANDROID_HOME/build-tools/${aapt2BuildTools}/aapt2
    org.gradle.java.home=$JAVA_HOME
    org.gradle.jvmargs=-Xmx3G -XX:MaxMetaspaceSize=1G -XX:ReservedCodeCacheSize=256m
    org.gradle.daemon=false
    kotlin.compiler.execution.strategy=in-process
    EOF

    # Signed with the key DESK_KEYSTORE, DESK_KEYSTORE_PASSWORD, DESK_KEY_ALIAS
    # and DESK_KEY_PASSWORD name, where all four are set; with the debug key
    # otherwise (app/android/app/build.gradle.kts).
    if [ -z "''${DESK_KEYSTORE:-}" ]; then
      echo "DESK_KEYSTORE is not set: signing with the debug key." >&2
    fi

    # The build number is the commit's time, so a newer build is larger: the
    # app compares it with the newest release's to offer the update.
    build="$(${pkgs.git}/bin/git log -1 --format=%ct)"
    cd "$copy"
    ${pkgs.flutter}/bin/flutter build apk --release \
      --target-platform android-arm64 \
      --build-number="$build" \
      --build-name=0.1.0

    out="$root/app/build/android"
    ${pkgs.coreutils}/bin/mkdir -p "$out"
    apk="$out/desk-$build.apk"
    ${pkgs.coreutils}/bin/cp "$copy/build/app/outputs/flutter-apk/app-release.apk" "$apk"
    printf '%s\n' "$apk"
  '';

  # CI's release: the key from the repository's secrets (the keystore
  # base64-encoded), the APK built with it, and the `android` release
  # replaced with it. The app installs from that release.
  release = ''
    set -euo pipefail
    revision="''${GITHUB_SHA:?Set GITHUB_SHA to the commit being released}"
    [[ "$revision" =~ ^[0-9a-f]{40}$ ]]
    : "''${DESK_KEYSTORE_BASE64:?Set DESK_KEYSTORE_BASE64}"
    : "''${DESK_KEYSTORE_PASSWORD:?Set DESK_KEYSTORE_PASSWORD}"
    keys="$(${pkgs.coreutils}/bin/mktemp -d)"
    trap '${pkgs.coreutils}/bin/rm -rf "$keys"' EXIT
    printf '%s' "$DESK_KEYSTORE_BASE64" | ${pkgs.coreutils}/bin/base64 --decode > "$keys/desk.jks"
    export DESK_KEYSTORE="$keys/desk.jks" DESK_KEY_ALIAS=desk
    export DESK_KEY_PASSWORD="$DESK_KEYSTORE_PASSWORD"
    apk="$(${lib.getExe config.flake.apps.android-apk} | ${pkgs.coreutils}/bin/tail -n 1)"
    ${pkgs.coreutils}/bin/test -f "$apk"
    ${pkgs.gh}/bin/gh release delete android --yes --cleanup-tag || true
    ${pkgs.gh}/bin/gh release create android "$apk" \
      --title "Android" \
      --notes "desk for Android, built from $revision. Install the APK on the phone once; it updates itself from here." \
      --target "$revision" \
      --latest=false
  '';
in
{
  tasks = {
    android-apk = {
      description = "Build desk's Android APK (signed with DESK_KEYSTORE where set)";
      body = build;
    };
    android-release = {
      description = "Build the signed APK and replace the android release with it (CI)";
      body = release;
    };
  };
}
