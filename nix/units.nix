# The units that nix/nixos.nix makes, as systemd is given them: what a host
# adds to a deskd holds for all that outlives it too. Only evaluated, for
# NixOS on every machine.
{
  inputs,
  lib,
  pkgs,
  ...
}:
let
  hostOf =
    backend:
    (inputs.nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        inputs.self.nixosModules.desk
        {
          system.stateVersion = "26.11";
          services.desk = {
            enable = true;
            user = "worker";
            inherit backend;
            instances.friend = {
              user = "friend";
              inherit backend;
            };
          };
          # What a host adds to one of them.
          systemd.services.deskd-friend.serviceConfig = {
            Slice = "friends.slice";
            InaccessiblePaths = [ "/home/worker" ];
            MemoryMax = "8G";
          };
        }
      ];
    }).config.systemd.services;

  names = host: lib.filter (lib.hasPrefix "deskd") (lib.attrNames host);
  confined =
    service:
    removeAttrs service.serviceConfig [
      "ExecStart"
      "ExecCondition"
    ];
  runs = service: service.serviceConfig.ExecStart;

  kelp = hostOf "kelp";
  old = hostOf "typescript";

  wrong = lib.filter (each: !each.holds) [
    {
      what = "the old backend has two units for each deskd";
      holds =
        names old == [
          "deskd"
          "deskd-friend"
          "deskd-friend-shells"
          "deskd-shells"
        ];
    }
    {
      what = "the one in Kelp has a third, which holds the sessions";
      holds =
        names kelp == [
          "deskd"
          "deskd-friend"
          "deskd-friend-sessions"
          "deskd-friend-shells"
          "deskd-sessions"
          "deskd-shells"
        ];
    }
    {
      what = "a shell and a session are as confined as their deskd";
      holds = lib.all (name: confined kelp."deskd-friend-${name}" == confined kelp.deskd-friend) [
        "shells"
        "sessions"
      ];
    }
    {
      what = "the host's additions are there at all, and only for the one that they are for";
      holds =
        kelp.deskd-friend-sessions.serviceConfig.Slice == "friends.slice"
        && kelp.deskd-friend-sessions.serviceConfig.User == "friend"
        && !(kelp.deskd-sessions.serviceConfig ? Slice)
        && kelp.deskd-sessions.serviceConfig.User == "worker";
    }
    {
      what = "each holder runs its own part of the installed package, on the home of its deskd";
      holds =
        runs kelp.deskd-friend-shells == "/etc/desk/friend/deskd/bin/desk-shells"
        && runs kelp.deskd-friend-sessions == "/etc/desk/friend/deskd/bin/desk-shells sessions"
        && kelp.deskd-friend-sessions.environment.DESK_HOME == kelp.deskd-friend.environment.DESK_HOME;
    }
    {
      what = "a switch back leaves the sessions to deskd, which ends them when it hands over";
      holds =
        !kelp.deskd-sessions.unitConfig.X-StopOnRemoval
        && lib.hasSuffix "/etc/desk/friend/deskd/lib/deskd/sessions" kelp.deskd-friend-sessions.serviceConfig.ExecCondition;
    }
    {
      what = "deskd starts no holder itself, and a switch restarts none of them";
      holds =
        kelp.deskd.environment.DESK_SHELLS == "unit"
        && lib.all (name: !kelp.${name}.restartIfChanged) (names kelp);
    }
  ];
in
{
  flake.output.checks.nixos-units = pkgs.runCommandLocal "desk-nixos-units" { } ''
    ${lib.optionalString (wrong != [ ]) ''
      echo ${lib.escapeShellArg "not so: ${lib.concatMapStringsSep "; " (each: each.what) wrong}"} >&2
      exit 1
    ''}
    touch $out
  '';
}
