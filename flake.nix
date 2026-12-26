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
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    core-flake = {
      url = "github:purplenoodlesoop/core-flake/504de195d908bc0dd0c6f0b73f60efedeb7aead0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    kelp.url = "github:purplenoodlesoop/kelp/5e7ded4732ffac2fc49ac4fb0621d0a574ab69c8";
  };

  outputs =
    { core-flake, ... }@inputs:
    with core-flake;
    lib.evalFlake {
      specialArgs = { inherit inputs; };

      perSystem.imports = with nixosModules; [
        tasks
        ci
        ./nix/proto.nix
        ./nix/deskd.nix
        ./nix/units.nix
        ./nix/app.nix
        ./nix/macos.nix
        ./nix/android.nix
        ./nix/tasks.nix
      ];

      topLevel.homeManagerModules = rec {
        desk = import ./nix/home.nix inputs.self;
        default = desk;
      };

      topLevel.nixosModules = rec {
        desk = import ./nix/nixos.nix inputs.self;
        default = desk;
      };
    };
}
