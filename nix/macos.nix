{
  pkgs,
  lib,
  config,
  ...
}:
let
  # The one tool this task expects to find on the machine rather than in the
  # store: Xcode, which Apple licenses to a person and a machine rather than to
  # a store path, and without which no macOS bundle is linked or signed at all.
  xcodebuild = "/usr/bin/xcodebuild";

  # What copies the SDK. `--copy-unsafe-links` is what tells the store's links
  # from a framework's own: the store's leave the copy and are followed, while
  # `Versions/Current`, and the binary and `Resources` beside it, point within
  # their own framework and stay links -- a bundle that has lost them is one
  # `codesign` will not accept.
  copySdk = "${pkgs.rsync}/bin/rsync --archive --copy-unsafe-links --chmod=Du+rwx,Fu+rw";

  # The Ghostty revision libghostty 0.0.13 pins in its `ghostty.version`. The
  # task refuses to build when the locked libghostty pins another, so a
  # package upgrade cannot quietly compile the wrong terminal engine.
  ghosttyRev = "e3ac62001ef2a6c9c4b4bb4231535c1c3c3e4ae3";
  ghosttySrc = pkgs.fetchFromGitHub {
    owner = "ghostty-org";
    repo = "ghostty";
    rev = ghosttyRev;
    hash = "sha256-Cg8sjLUtpnybfJbyiSBoVAmxS8qJs+QPoWuSB++HnIU=";
  };

  # Ghostty's own `build.zig.zon.nix` at that revision, copied into the
  # repository because importing it from the fetched source would be
  # import-from-derivation. It is every Zig package the build may ask for,
  # unpacked where Zig looks for them, so the compile never reaches the
  # network.
  ghosttyDeps = pkgs.callPackage ./ghostty-deps.nix { name = "ghostty-zig-packages-${ghosttyRev}"; };

  # That revision asks for Zig 0.16 at least, and Zig breaks its build API
  # between releases, so it gets the release it was written for.
  zig = pkgs.zig_0_16;

  needsAMac = ''
    set -euo pipefail
    printf '%s\n' 'macos-app needs a Mac: Xcode links and signs the bundle, and Xcode runs on macOS only.' >&2
    exit 1
  '';

  build = ''
    set -euo pipefail
    cd "$(${pkgs.git}/bin/git rev-parse --show-toplevel)"

    if ! ${xcodebuild} -version >/dev/null 2>&1; then
      printf '%s\n' 'macos-app needs Xcode, and ${xcodebuild} does not answer: install Xcode and point xcode-select at it.' >&2
      exit 1
    fi

    cache="''${XDG_CACHE_HOME:-$HOME/.cache}/desk"

    # Flutter's macOS build thins FlutterMacOS.framework where it lies, and in
    # `pkgs.flutter` that framework is a link into the read-only store, so the
    # SDK Flutter is given is a writable copy of the store's, named after the
    # store path it stands for.
    FLUTTER_ROOT="$cache/flutter/${baseNameOf pkgs.flutter.outPath}"
    export FLUTTER_ROOT
    if [ ! -d "$FLUTTER_ROOT" ]; then
      printf '%s\n' "macos-app: copying the Flutter SDK into $FLUTTER_ROOT" >&2
      staging="$FLUTTER_ROOT.staging.$$"
      trap '${pkgs.coreutils}/bin/rm -rf "$staging"' EXIT
      ${pkgs.coreutils}/bin/rm -rf "$staging"
      ${pkgs.coreutils}/bin/mkdir -p "$staging"
      ${copySdk} '${pkgs.flutter}/' "$staging/"
      ${pkgs.coreutils}/bin/rm -f "$staging/bin/dart"
      ${pkgs.coreutils}/bin/ln -s cache/dart-sdk/bin/dart "$staging/bin/dart"
      if [ -d "$FLUTTER_ROOT" ]; then
        ${pkgs.coreutils}/bin/rm -rf "$staging"
      else
        ${pkgs.coreutils}/bin/mv "$staging" "$FLUTTER_ROOT"
      fi
      trap - EXIT
    fi

    # Build hooks see only a short list of environment variables, so neither
    # GHOSTTY_SRC nor ZIG_GLOBAL_CACHE_DIR reaches libghostty's. What does is
    # where the package lies and PATH: its hook compiles from a `ghostty/`
    # directory two levels above the package, which for a hosted package is
    # the pub cache's `hosted/` directory. The app's packages therefore live
    # in a pub cache of desk's own, with the Ghostty source Nix fetched in
    # that place, and the Zig on PATH is one that finds Ghostty's Zig
    # packages where Nix put them.
    PUB_CACHE="$cache/pub-cache"
    export PUB_CACHE

    ghostty="$PUB_CACHE/hosted/ghostty"
    if [ "$(${pkgs.coreutils}/bin/cat "$ghostty/.desk-source" 2>/dev/null || true)" != '${ghosttySrc}' ]; then
      ${pkgs.coreutils}/bin/rm -rf "$ghostty"
      ${pkgs.coreutils}/bin/mkdir -p "$ghostty"
      ${pkgs.rsync}/bin/rsync --archive --chmod=Du+rwx,Fu+rw '${ghosttySrc}/' "$ghostty/"
      # Ghostty's build reads its version from git when it sees a checkout;
      # an empty `.git` is what libghostty's hook leaves in an unpacked
      # tarball for the same reason.
      ${pkgs.coreutils}/bin/mkdir -p "$ghostty/.git"
      printf '%s' '${ghosttySrc}' > "$ghostty/.desk-source"
    fi

    zigCache="$cache/zig"
    if [ "$(${pkgs.coreutils}/bin/cat "$zigCache/.desk-packages" 2>/dev/null || true)" != '${ghosttyDeps}' ]; then
      ${pkgs.coreutils}/bin/rm -rf "$zigCache"
      ${pkgs.coreutils}/bin/mkdir -p "$zigCache/p"
      # Real, writable directories: Zig writes beside each package and walks
      # out of them through `..`, which a link into the store breaks.
      ${pkgs.rsync}/bin/rsync --archive --chmod=Du+rwx,Fu+rw '${ghosttyDeps}/' "$zigCache/p/"
      printf '%s' '${ghosttyDeps}' > "$zigCache/.desk-packages"
    fi

    zigBin="$cache/zig-bin"
    ${pkgs.coreutils}/bin/mkdir -p "$zigBin"
    printf '#!/bin/sh\nZIG_GLOBAL_CACHE_DIR=%s exec %s "$@"\n' "$zigCache" '${zig}/bin/zig' > "$zigBin/zig"
    ${pkgs.coreutils}/bin/chmod +x "$zigBin/zig"
    PATH="$zigBin:$PATH"
    export PATH

    # The contract's Dart bindings are never committed, so they are put where
    # the app's imports say they are before anything compiles them.
    ${lib.getExe config.flake.apps.codegen}

    cd app
    ${pkgs.flutter}/bin/flutter pub get

    pinned="$(${pkgs.coreutils}/bin/cat "$(${pkgs.jq}/bin/jq --raw-output '.packages[] | select(.name == "libghostty") | .rootUri | sub("file://"; "")' .dart_tool/package_config.json)/ghostty.version")"
    if [ "$pinned" != '${ghosttyRev}' ]; then
      printf '%s\n' "macos-app: the locked libghostty pins Ghostty $pinned, but nix/macos.nix fetches ${ghosttyRev}: update ghosttyRev, its hash and nix/ghostty-deps.nix together." >&2
      exit 1
    fi

    # The build number is the commit's time, so a newer build is larger.
    ${pkgs.flutter}/bin/flutter build macos --release --build-number="$(${pkgs.git}/bin/git log -1 --format=%ct)"

    products="$PWD/build/macos/Build/Products/Release"
    shopt -s nullglob
    apps=("$products"/*.app)
    shopt -u nullglob
    if [ "''${#apps[@]}" -ne 1 ]; then
      printf '%s\n' "expected one .app under $products, found ''${#apps[@]}" >&2
      exit 1
    fi
    built="''${apps[0]}"

    # Signed as its owner's, so that macOS knows each new build as the same
    # app: with Flutter's own, which names nobody, what the owner has allowed
    # it is asked for again after every update. A machine without a Developer
    # ID keeps that one.
    identity="''${DESK_SIGN_IDENTITY:-$(/usr/bin/security find-identity -v -p codesigning | ${pkgs.gnused}/bin/sed -n 's/.*) \([0-9A-F]\{40\}\) "Developer ID Application:.*/\1/p' | ${pkgs.coreutils}/bin/head -n 1)}"
    if [ -n "$identity" ]; then
      sign() { /usr/bin/codesign --force --options runtime --timestamp --sign "$identity" "$@"; }
      # What is inside comes first, since the app's signature covers it.
      while IFS= read -r inner; do
        sign "$inner"
      done < <(${pkgs.findutils}/bin/find "$built/Contents/Frameworks" -depth \( -name '*.dylib' -o -name '*.framework' \))
      sign --entitlements macos/Runner/Release.entitlements "$built"
      /usr/bin/codesign --verify --deep --strict "$built"
    else
      printf '%s\n' 'macos-app: no Developer ID here, so the app is signed as nobody'"'"'s.' >&2
    fi

    # Installed in place of the old one, which is moved aside first, so a
    # copy that fails halfway never leaves a broken bundle where the old one
    # was.
    target="$HOME/Applications/$(${pkgs.coreutils}/bin/basename "$built")"
    aside="$target.previous"
    ${pkgs.coreutils}/bin/mkdir -p "$HOME/Applications"
    ${pkgs.coreutils}/bin/rm -rf "$aside"
    if [ -e "$target" ]; then
      ${pkgs.coreutils}/bin/mv "$target" "$aside"
    fi
    if ! /usr/bin/ditto "$built" "$target"; then
      ${pkgs.coreutils}/bin/rm -rf "$target"
      if [ -e "$aside" ]; then
        ${pkgs.coreutils}/bin/mv "$aside" "$target"
      fi
      printf '%s\n' "macos-app: could not copy $built to $target; the previous bundle is back in place." >&2
      exit 1
    fi
    ${pkgs.coreutils}/bin/rm -rf "$aside"
    printf '%s\n' "$target"
  '';
in
{
  tasks.macos-app = {
    description = "Build desk.app on a Mac and install it to ~/Applications";
    body = if pkgs.stdenv.hostPlatform.isDarwin then build else needsAMac;
  };
}
