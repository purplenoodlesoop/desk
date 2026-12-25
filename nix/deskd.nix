# The backend in Kelp (deskd/), beside the one in TypeScript (backend.nix) until it takes its place.
{
  pkgs,
  lib,
  inputs,
  protoSrc,
  protoFiles,
  parity,
  oldDeskd,
  ...
}:
let
  inherit (inputs) kelp;
  inherit (pkgs.stdenv.hostPlatform) system;
  tools = kelp.packages.${system};
  inherit (kelp.inputs.nixpkgs.legacyPackages.${system}) protobuf;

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
    };
  };

  programs = project.packages.${system};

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
