{
  description = "desk — a lean macOS workstation for Claude Code";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    core-flake = {
      url = "github:purplenoodlesoop/core-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { core-flake, ... }@inputs:
    with core-flake;
    lib.evalFlake {
      specialArgs = { inherit inputs; };

      perSystem.imports = with nixosModules; [
        tasks
        ./nix/proto.nix
        ./nix/backend.nix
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
