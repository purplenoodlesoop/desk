{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
{
  # The app needs all of Flutter, and nothing else does.
  ci.parts.app = [ "app" ];

  tasks = {
    check = {
      description = "Run every check: the contract, the backend and the app";
      body = ''
        set -euo pipefail
        cd "$(${pkgs.git}/bin/git rev-parse --show-toplevel)"
        nix flake check --print-build-logs
      '';
    };

    codegen = {
      description = "Materialise the contract's generated code for editors (never committed)";
      body = ''
        set -euo pipefail
        root="$(${pkgs.git}/bin/git rev-parse --show-toplevel)"
        dart_out="$root/app/lib/gen"
        rm -rf "$dart_out"
        mkdir -p "$dart_out"
        cp -r ${config.flake.packages.proto-dart}/. "$dart_out/"
        chmod -R u+w "$dart_out"
      '';
    };

    fmt = {
      description = "Format Kelp, Nix and the contract";
      body = ''
        set -euo pipefail
        cd "$(${pkgs.git}/bin/git rev-parse --show-toplevel)"
        ${inputs.kelp.packages.${pkgs.stdenv.hostPlatform.system}.kelp}/bin/kelp fmt deskd
        ${pkgs.nixfmt}/bin/nixfmt flake.nix nix/*.nix
        ${pkgs.buf}/bin/buf format -w
      '';
    };
  };
}
