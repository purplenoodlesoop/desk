{
  lib,
  pkgs,
  protoSrc,
  protoFiles,
  ...
}:
let
  inherit (lib.fileset) toSource unions;

  nodejs = pkgs.nodejs_26;
  nodeGyp = "${nodejs}/lib/node_modules/npm/node_modules/node-gyp/bin/node-gyp.js";

  manifests = toSource {
    root = ../backend;
    fileset = unions [
      ../backend/package.json
      ../backend/package-lock.json
    ];
  };

  npmDeps = pkgs.fetchNpmDeps {
    name = "deskd-npm-deps";
    src = manifests;
    hash = "sha256-bOfvB2NuMOUA8M2NbS4oXz/G0NXex///+vXwH79XxEM=";
  };

  # Install scripts stay off: the two native addons are compiled here from
  # source against Node 26's headers, and their prebuilt binaries are deleted
  # so nothing built elsewhere is ever loaded.
  deps = pkgs.buildNpmPackage {
    pname = "deskd-node-modules";
    version = "0.1.0";
    src = manifests;
    inherit nodejs npmDeps;
    npmFlags = [ "--ignore-scripts" ];
    dontNpmBuild = true;
    nativeBuildInputs = [ nodejs.python ];
    postBuild = ''
      for addon in node-pty better-sqlite3; do
        rm -rf node_modules/$addon/prebuilds node_modules/$addon/build
      done
      (cd node_modules/node-pty && node ${nodeGyp} rebuild --nodedir=${nodejs})
      (cd node_modules/better-sqlite3 && node ${nodeGyp} rebuild --release --force_build=1 --nodedir=${nodejs})
      for addon in node-pty better-sqlite3; do
        mkdir -p kept/$addon
        find node_modules/$addon/build/Release -maxdepth 1 -type f \( -name '*.node' -o -name spawn-helper \) -exec cp {} kept/$addon/ \;
        rm -rf node_modules/$addon/build
        mkdir -p node_modules/$addon/build
        mv kept/$addon node_modules/$addon/build/Release
      done
    '';
    installPhase = ''
      runHook preInstall
      mkdir -p $out
      cp -r node_modules $out/
      runHook postInstall
    '';
  };

  protocGenEs = pkgs.writeShellScript "protoc-gen-es" ''
    exec ${nodejs}/bin/node ${deps}/node_modules/@bufbuild/protoc-gen-es/bin/protoc-gen-es "$@"
  '';

  proto-ts = pkgs.runCommand "desk-proto-ts" { nativeBuildInputs = [ pkgs.protobuf ]; } ''
    mkdir -p "$out"
    protoc \
      --plugin=protoc-gen-es=${protocGenEs} \
      --es_out="$out" \
      --es_opt=target=js+dts,import_extension=js \
      -I ${protoSrc} -I ${pkgs.protobuf}/include \
      ${protoFiles}
  '';

  source = toSource {
    root = ../backend;
    fileset = unions [
      ../backend/package.json
      ../backend/package-lock.json
      ../backend/tsconfig.json
      ../backend/.oxlintrc.json
      ../backend/src
      ../backend/test
      ../backend/drizzle
    ];
  };

  # On a Mac, the phone's Apple emoji: one face of the system font with only
  # its 96 px bitmaps, a tenth of the file; deskd makes it once and serves it
  # to its peers (src/host/emoji.ts). Never shipped in an app.
  emojiTool =
    pkgs.writers.writePython3 "desk-emoji"
      {
        libraries = [ pkgs.python3Packages.fonttools ];
      }
      ''
        import sys
        from fontTools.ttLib import TTCollection

        font = TTCollection(sys.argv[1]).fonts[0]
        strikes = font["sbix"].strikes
        for size in [s for s in strikes if s != 96]:
            del strikes[size]
        font.save(sys.argv[2])
      '';

  deskd = pkgs.stdenvNoCC.mkDerivation {
    pname = "deskd";
    version = "0.1.0";
    src = source;
    nativeBuildInputs = [
      nodejs
      pkgs.makeWrapper
    ];
    dontConfigure = true;
    buildPhase = ''
      runHook preBuild
      export HOME=$TMPDIR
      cp -r ${deps}/node_modules node_modules
      chmod -R u+w node_modules
      npm prune --omit=dev --ignore-scripts --offline --no-audit --no-fund
      rm -rf src/gen
      cp -r ${proto-ts} src/gen
      chmod -R u+w src/gen
      runHook postBuild
    '';
    installPhase = ''
      runHook preInstall
      mkdir -p $out/lib/deskd $out/bin
      cp -r package.json src drizzle node_modules $out/lib/deskd/
      makeWrapper ${nodejs}/bin/node $out/bin/deskd --add-flags $out/lib/deskd/src/main.ts ${lib.optionalString pkgs.stdenv.hostPlatform.isDarwin "--set DESK_EMOJI_TOOL ${emojiTool}"}
      makeWrapper ${nodejs}/bin/node $out/bin/desk-shells --add-flags $out/lib/deskd/src/shell/main.ts
      runHook postInstall
    '';
    meta = {
      description = "The desk backend: Claude sessions and shells behind one gRPC socket";
      mainProgram = "deskd";
      platforms = lib.platforms.darwin ++ lib.platforms.linux;
    };
  };

  backendCheck =
    pkgs.runCommand "desk-backend-check"
      {
        nativeBuildInputs = [
          nodejs
          pkgs.typescript
          pkgs.oxlint
        ];
        OXLINT_TSGOLINT_PATH = "${pkgs.tsgolint}/bin/tsgolint";
      }
      ''
        export HOME=$TMPDIR
        cp -r ${source} work
        chmod -R u+w work
        cd work
        ln -s ${deps}/node_modules node_modules
        cp -r ${proto-ts} src/gen
        chmod -R u+w src/gen
        if grep -q '"node_modules/@anthropic-ai/claude-agent-sdk-' package-lock.json; then
          echo "package-lock.json pulls in the Agent SDK's bundled claude binaries" >&2
          exit 1
        fi
        tsc --noEmit -p .
        oxlint --deny-warnings --type-aware src test
        node --test 'test/**/*.test.ts'
        touch $out
      '';
  # What this backend does, for the one in Kelp to be compared with
  # (nix/deskd.nix): each script of backend/parity prints one file.
  parity =
    pkgs.runCommand "deskd-parity"
      {
        nativeBuildInputs = [ nodejs ];
      }
      ''
        cp -r ${source} work
        chmod -R u+w work
        cp -r ${../backend/parity} work/parity
        cd work
        ln -s ${deps}/node_modules node_modules
        cp -r ${proto-ts} src/gen
        chmod -R u+w src/gen
        mkdir $out
        for script in parity/*.ts; do
          node $script $out > $out/$(basename $script .ts).json
        done
      '';
  # A story of backend/sides, lived by the deskd of these packages one after
  # another, with a stand-in for Claude Code: what was answered and told.
  sides = pkgs.runCommandLocal "deskd-sides" { } ''
    mkdir $out
    cp ${../backend/sides}/*.ts $out/
  '';
  lived =
    story: packages:
    pkgs.runCommand "deskd-lived-${lib.replaceStrings [ " " ] [ "-" ] story}"
      {
        nativeBuildInputs = [ nodejs ];
        # Two servers on the sockets of a folder of its own.
        __darwinAllowLocalNetworking = true;
        DRIVE_PATH = lib.makeBinPath [
          pkgs.coreutils
          pkgs.procps
        ];
        DRIVE_AGENT = "${fakeAgent}/fake-agent";
      }
      ''
        export TMPDIR=$(mktemp -d /tmp/sides.XXXXXX)
        node ${sides}/drive.ts ${lib.escapeShellArg story} ${lib.concatStringsSep "," packages} > $out
      '';

  # An agent that speaks its protocol by the official library, for tests.
  fakeAgent = pkgs.runCommandLocal "fake-agent" { nativeBuildInputs = [ pkgs.makeWrapper ]; } ''
    mkdir "$out"
    cp ${../backend/test/fake-agent.ts} "$out/fake-agent.ts"
    ln -s ${deskd}/lib/deskd/node_modules "$out/node_modules"
    makeWrapper ${nodejs}/bin/node "$out/fake-agent" --add-flags "$out/fake-agent.ts"
  '';
in
{
  _module.args = {
    inherit
      parity
      emojiTool
      sides
      lived
      fakeAgent
      nodejs
      ;
    oldDeskd = deskd;
  };

  flake.packages = {
    inherit deskd proto-ts;
    deskd-node-modules = deps;
  };

  flake.output.checks.backend = backendCheck;

  tasks.deskd-dev = {
    description = "Run deskd from the working tree (DESK_HOME defaults to .desk-dev), restarting on changes";
    body = ''
      set -euo pipefail
      root="$(${pkgs.git}/bin/git rev-parse --show-toplevel)"
      cd "$root/backend"
      rm -rf src/gen
      cp -r ${proto-ts} src/gen
      chmod -R u+w src/gen
      if [ ! -e node_modules ]; then
        ln -s ${deps}/node_modules node_modules
      fi
      export DESK_HOME="''${DESK_HOME:-$root/.desk-dev}"
      exec ${nodejs}/bin/node --watch-path=src src/main.ts
    '';
  };
}
