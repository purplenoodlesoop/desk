{
  task,
  flutter,
  parts,
  pkgs,
  inputs,
  system,
  ...
}:
let
  updates = import ./updates.nix { inherit pkgs inputs; };

  # The one tool this task expects to find on the machine rather than in the
  # store: Xcode, which Apple licenses to a person and a machine rather than to
  # a store path, and without which no macOS bundle is linked or signed at all.
  xcodebuild = "/usr/bin/xcodebuild";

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
in
{
  macos-app = task {
    about = "Build desk.app on a Mac, signed";
    on = "darwin";
    tools = [
      flutter.sdk
      parts.app.lay
      pkgs.findutils
      pkgs.git
      pkgs.gnused
      pkgs.jq
      pkgs.rsync
    ];
    run = ''
      if ! ${xcodebuild} -version >/dev/null 2>&1; then
        printf '%s\n' 'macos-app needs Xcode, and ${xcodebuild} does not answer: install Xcode and point xcode-select at it.' >&2
        exit 1
      fi

      cache="''${XDG_CACHE_HOME:-$HOME/.cache}/desk"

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
      if [ "$(cat "$ghostty/.desk-source" 2>/dev/null || true)" != '${ghosttySrc}' ]; then
        rm -rf "$ghostty"
        mkdir -p "$ghostty"
        rsync --archive --chmod=Du+rwx,Fu+rw '${ghosttySrc}/' "$ghostty/"
        # Ghostty's build reads its version from git when it sees a checkout;
        # an empty `.git` is what libghostty's hook leaves in an unpacked
        # tarball for the same reason.
        mkdir -p "$ghostty/.git"
        printf '%s' '${ghosttySrc}' > "$ghostty/.desk-source"
      fi

      zigCache="$cache/zig"
      if [ "$(cat "$zigCache/.desk-packages" 2>/dev/null || true)" != '${ghosttyDeps}' ]; then
        rm -rf "$zigCache"
        mkdir -p "$zigCache/p"
        # Real, writable directories: Zig writes beside each package and walks
        # out of them through `..`, which a link into the store breaks.
        rsync --archive --chmod=Du+rwx,Fu+rw '${ghosttyDeps}/' "$zigCache/p/"
        printf '%s' '${ghosttyDeps}' > "$zigCache/.desk-packages"
      fi

      zigBin="$cache/zig-bin"
      mkdir -p "$zigBin"
      printf '#!/bin/sh\nZIG_GLOBAL_CACHE_DIR=%s exec %s "$@"\n' "$zigCache" '${zig}/bin/zig' > "$zigBin/zig"
      chmod +x "$zigBin/zig"
      PATH="$zigBin:$PATH"
      export PATH

      # The contract's Dart bindings are never committed, so they are put where
      # the app's imports say they are before anything compiles them.
      lay-app

      cd app
      flutter pub get

      pinned="$(cat "$(jq --raw-output '.packages[] | select(.name == "libghostty") | .rootUri | sub("file://"; "")' .dart_tool/package_config.json)/ghostty.version")"
      if [ "$pinned" != '${ghosttyRev}' ]; then
        printf '%s\n' "macos-app: the locked libghostty pins Ghostty $pinned, but nix/macos.nix fetches ${ghosttyRev}: update ghosttyRev, its hash and nix/ghostty-deps.nix together." >&2
        exit 1
      fi

      # The build number is the commit's time, so a newer build is larger.
      flutter build macos --release --build-number="$(git log -1 --format=%ct)" \
        --dart-define=DESK_UPDATES=${updates.files} \
        --dart-define=DESK_UPDATE_LINE=${updates.line}

      products="$PWD/build/macos/Build/Products/Release"
      shopt -s nullglob
      apps=("$products"/*.app)
      shopt -u nullglob
      if [ "''${#apps[@]}" -ne 1 ]; then
        printf '%s\n' "expected one .app under $products, found ''${#apps[@]}" >&2
        exit 1
      fi
      built="''${apps[0]}"

      # The outer signature seals the two signed helpers and their build stamp.
      backend="$built/Contents/Resources/deskd"
      mkdir -p "$backend/bin" "$backend/lib/deskd"
      cp ${parts.deskd}/bin/{deskd,desk-shells} "$backend/bin/"
      cp ${parts.deskd}/lib/deskd/* "$backend/lib/deskd/"
      chmod u+w "$backend/bin/"* "$backend/lib/deskd/build"
      git log -1 --format=%ct > "$backend/lib/deskd/build"

      # Signed as its owner's, so that macOS knows each new build as the same
      # app: with Flutter's own, which names nobody, what the owner has allowed
      # it is asked for again after every update. A machine without a Developer
      # ID keeps that one.
      identity="''${DESK_SIGN_IDENTITY:-$(/usr/bin/security find-identity -v -p codesigning | sed -n 's/.*) \([0-9A-F]\{40\}\) "Developer ID Application:.*/\1/p' | head -n 1)}"
      if [ -n "$identity" ] && [ "$identity" != - ]; then
        sign() { /usr/bin/codesign --force --options runtime --timestamp --sign "$identity" "$@"; }
        sign "$backend/bin/deskd"
        sign "$backend/bin/desk-shells"
        # What is inside comes first, since the app's signature covers it.
        while IFS= read -r inner; do
          sign "$inner"
        done < <(find "$built/Contents/Frameworks" "$built/Contents/XPCServices" -depth \( -name '*.dylib' -o -name '*.framework' -o -name '*.xpc' \))
        sign --entitlements macos/Runner/Release.entitlements "$built"
        /usr/bin/codesign --verify --deep --strict "$built"
      else
        /usr/bin/codesign --force --sign - "$backend/bin/deskd"
        /usr/bin/codesign --force --sign - "$backend/bin/desk-shells"
        /usr/bin/codesign --force --sign - --entitlements macos/Runner/Release.entitlements "$built"
        /usr/bin/codesign --verify --deep --strict "$built"
        printf '%s\n' 'macos-app: no Developer ID here, so the app is signed as nobody'"'"'s.' >&2
      fi
      printf '%s\n' "$built"
    '';
  };

  macos-release = task {
    about = "Build desk.app as macos-app does and let Apple notarize it: the desk-macos.zip that anyone can open, and that publish-update sends to the ones installed";
    on = "darwin";
    tools = [
      inputs.molt.packages.${system}.molt
      parts.macos-app
    ];
    run = ''
      team="''${DESK_DEVELOPMENT_TEAM:?macos-release signs with your Apple developer team: set DESK_DEVELOPMENT_TEAM}"
      macos-app
      rm -f app/build/macos/desk-macos.zip
      molt notarize app/build/macos/Build/Products/Release/desk.app "$team" "$PWD/app/build/macos/desk-macos.zip"
    '';
  };

  macos-install = task {
    about = "Put the desk.app that macos-app built into ~/Applications, for the first time; from then on it updates itself";
    on = "darwin";
    run = ''
      built="$PWD/app/build/macos/Build/Products/Release/desk.app"
      target="$HOME/Applications/desk.app"
      if [ ! -d "$built" ]; then
        printf '%s\n' "macos-install: there is no $built yet: nix run .#macos-app makes it" >&2
        exit 1
      fi
      # A desk that updates itself goes by what lies here: changed under it, it would take itself for the
      # new one and never offer to relaunch.
      if /usr/bin/pgrep -f "^$target/Contents/MacOS/desk" >/dev/null &&
        /usr/bin/plutil -extract MoltKey raw "$target/Contents/Info.plist" >/dev/null 2>&1; then
        printf '%s\n' "macos-install: desk is running, and takes what publish-update signs by itself; to put this one there by hand, quit it first" >&2
        exit 1
      fi
      # The old one is moved aside first, so a copy that fails halfway never leaves a broken bundle.
      aside="$target.previous"
      mkdir -p "$HOME/Applications"
      rm -rf "$aside"
      if [ -e "$target" ]; then
        mv "$target" "$aside"
      fi
      if ! /usr/bin/ditto "$built" "$target"; then
        rm -rf "$target"
        if [ -e "$aside" ]; then
          mv "$aside" "$target"
        fi
        printf '%s\n' "macos-install: could not copy $built to $target; the previous bundle is back in place." >&2
        exit 1
      fi
      rm -rf "$aside"
      printf '%s\n' "$target"
    '';
  };

  publish-update = task {
    about = "Sign the newest APK of the CI, and the Mac app that macos-release made, as updates of desk, put them into the release updates and tell every open desk; with a folder, into that instead, and nobody is told";
    on = "darwin";
    tools = [
      inputs.molt.packages.${system}.molt
      pkgs.aapt
      pkgs.bash
      pkgs.coreutils
      pkgs.curl
      pkgs.diffutils
      pkgs.gh
      pkgs.gnugrep
      pkgs.gnused
    ];
    run = ''
      export PUSH=${updates.push} FILES=${updates.files}
      exec bash ${./publish-update.sh} "$@"
    '';
  };
}
