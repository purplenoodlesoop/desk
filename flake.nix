{
  description = "desk — a lean macOS workstation for Claude Code";

  # Kelp and Go's standard library come compiled from here.
  nixConfig = {
    extra-substituters = [ "https://kelp.cachix.org" ];
    extra-trusted-public-keys = [
      "kelp.cachix.org-1:GgImd5oMm+wrKKQp8CZoYwxRtiYiahs4z9EBu0Wxf9M="
    ];
  };

  inputs = {
    core-flake.url = "github:purplenoodlesoop/core-flake";
    # How the app updates itself, and the program that signs its updates.
    molt = {
      url = "github:purplenoodlesoop/molt";
      inputs.core-flake.follows = "core-flake";
      inputs.nixpkgs.follows = "core-flake/nixpkgs";
    };
  };

  outputs =
    inputs:
    inputs.core-flake.lib.project {
      inherit inputs;
      parts = [
        ./nix/deskd.nix
        ./nix/units.nix
        ./nix/app.nix
        ./nix/macos.nix
      ];
      nixos = ./nix/nixos.nix;
      home = ./nix/home.nix;
      ci.signing = {
        keystore = "DESK_KEYSTORE_BASE64";
        password = "DESK_KEYSTORE_PASSWORD";
      };
    };
}
