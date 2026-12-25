# The backend in Kelp (deskd/), beside the one in TypeScript (backend.nix) until it takes its place.
{
  pkgs,
  lib,
  inputs,
  protoSrc,
  protoFiles,
  parity,
  oldDeskd,
  emojiTool,
  sides,
  lived,
  nodejs,
  ...
}:
let
  inherit (inputs) kelp;
  inherit (pkgs.stdenv.hostPlatform) system;
  tools = kelp.packages.${system};
  inherit (kelp.inputs.nixpkgs.legacyPackages.${system}) protobuf;

  # An agent that speaks its protocol by the official library, for tests.
  fakeAgent = pkgs.runCommandLocal "fake-agent" { nativeBuildInputs = [ pkgs.makeWrapper ]; } ''
    mkdir "$out"
    cp ${../backend/test/fake-agent.ts} "$out/fake-agent.ts"
    ln -s ${oldDeskd}/lib/deskd/node_modules "$out/node_modules"
    makeWrapper ${pkgs.nodejs_26}/bin/node "$out/fake-agent" --add-flags "$out/fake-agent.ts"
  '';

  project = kelp.lib.project {
    src = ../deskd;
    main = {
      deskd = "Main";
      desk-shells = "DeskShells";
      claude-trial = "ClaudeTrial";
    };
    systems = [ system ];
    # What the backend in TypeScript does in the same case.
    testFiles = {
      inherit parity;
      old-desk-shells = "${oldDeskd}/bin/desk-shells";
      fake-agent = "${fakeAgent}/fake-agent";
      # A build on Linux has no programs but its shell.
      tools = "${pkgs.coreutils}/bin";
    };
  };

  programs = project.packages.${system};

  # As the package of the old backend is laid out: a deskd that runs sees by
  # lib/deskd that another one is installed, and starts the desk-shells beside
  # it.
  package = pkgs.runCommandLocal "deskd-kelp" { nativeBuildInputs = [ pkgs.makeWrapper ]; } ''
    mkdir -p $out/bin $out/lib/deskd
    # deskd that hands over sees by this that the next one finds the sessions
    # that are held.
    touch $out/lib/deskd/sessions
    cp ${programs.deskd}/bin/deskd ${programs.desk-shells}/bin/desk-shells $out/bin/
    chmod u+w $out/bin/*
    ${lib.optionalString pkgs.stdenv.hostPlatform.isDarwin "wrapProgram $out/bin/deskd --set DESK_EMOJI_TOOL ${emojiTool}"}
  '';

  # Desk/V1, as protoc-gen-kelp writes them from the contract.
  messages =
    pkgs.runCommandLocal "deskd-messages"
      {
        nativeBuildInputs = [
          protobuf
          tools.kelp
          tools.protoc-gen-kelp
        ];
      }
      ''
        mkdir "$out"
        protoc -I ${protoSrc} -I ${protobuf}/include --kelp_out="$out" \
          --kelp_opt=types=${../deskd/desk.types} \
          ${protoFiles}
        kelp fmt "$out"
      '';
in
{
  flake.packages.deskd-kelp = package // {
    meta = {
      description = "The desk backend in Kelp, beside the one in TypeScript until it takes its place";
      mainProgram = "deskd";
    };
  };

  # nix build .#check, .#test.<Module> and .#doc, as in every project of Kelp.
  flake.output.legacyPackages = project.legacyPackages.${system};

  flake.output.checks =
    lib.mapAttrs' (name: lib.nameValuePair "deskd-${name}") project.checks.${system}
    // {
      deskd-messages = pkgs.runCommandLocal "deskd-messages-check" { } ''
        diff -ru ${../deskd/Desk} ${messages}/Desk || {
          echo "the contract changed: nix run .#deskd-messages"
          exit 1
        }
        touch "$out"
      '';

      # The same calls and the same words of Claude Code's give the same
      # answers and events, but for ids and times.
      deskd-sides = pkgs.runCommandLocal "deskd-sides-check" { } ''
        ${nodejs}/bin/node ${sides}/compare.ts ${lived "old" oldDeskd ""} ${lived "kelp" package "sessions"}
        touch "$out"
      '';
    };

  tasks = {
    deskd-messages = {
      description = "Write deskd/Desk/ from the contract";
      body = ''
        cd "$(git rev-parse --show-toplevel)/deskd"
        rm -rf Desk
        cp -R ${messages}/. .
        chmod -R u+w Desk
      '';
    };

    claude-trial = {
      description = "Try the exchange with the real Claude Code, once, and say what is otherwise than deskd takes it to be";
      body = ''
        set -eu
        claude=$(command -v claude)
        folder=$(mktemp -d /tmp/claude-trial.XXXXXX)
        mkdir "$folder/home" "$folder/project"
        DESK_HOME="$folder/home" ${programs.desk-shells}/bin/desk-shells sessions &
        holder=$!
        trap 'kill $holder; wait $holder || true; rm -rf "$folder"' EXIT
        sleep 1
        trial=${programs.claude-trial}/bin/claude-trial
        "$trial" ask "$claude" "$folder" "Run exactly this with the Bash tool, nothing else: touch made.txt"
        "$trial" answer "$claude" "$folder"
        [ -z "$(ls "$folder/project")" ] || echo "WRONG  a denied tool has run"
      '';
    };

    deskd-deps = {
      description = "Bring deskd's go.mod, go.sum and vendor.hash up to date with its imports";
      body = ''
        cd "$(git rev-parse --show-toplevel)/deskd"
        ${project.apps.${system}.deps.program}
      '';
    };
  };
}
