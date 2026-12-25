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
  host =
    (inputs.nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        inputs.self.nixosModules.desk
        {
          system.stateVersion = "26.11";
          services.desk = {
            enable = true;
            user = "worker";
            instances.friend.user = "friend";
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

  names = lib.filter (lib.hasPrefix "deskd") (lib.attrNames host);
  confined =
    service:
    removeAttrs service.serviceConfig [
      "ExecStart"
      "ExecCondition"
    ];
  runs = service: service.serviceConfig.ExecStart;

  wrong = lib.filter (each: !each.holds) [
    {
      what = "each deskd has one beside it that holds the shells, and one that holds the sessions";
      holds =
        names == [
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
      holds = lib.all (name: confined host."deskd-friend-${name}" == confined host.deskd-friend) [
        "shells"
        "sessions"
      ];
    }
    {
      what = "the host's additions are there at all, and only for the one that they are for";
      holds =
        host.deskd-friend-sessions.serviceConfig.Slice == "friends.slice"
        && host.deskd-friend-sessions.serviceConfig.User == "friend"
        && !(host.deskd-sessions.serviceConfig ? Slice)
        && host.deskd-sessions.serviceConfig.User == "worker";
    }
    {
      what = "each holder runs its own part of the installed package, on the home of its deskd";
      holds =
        runs host.deskd-friend-shells == "/etc/desk/friend/deskd/bin/desk-shells"
        && runs host.deskd-friend-sessions == "/etc/desk/friend/deskd/bin/desk-shells sessions"
        && host.deskd-friend-sessions.environment.DESK_HOME == host.deskd-friend.environment.DESK_HOME;
    }
    {
      what = "a switch back leaves the sessions to deskd, which ends them when it hands over";
      holds =
        !host.deskd-sessions.unitConfig.X-StopOnRemoval
        && lib.hasSuffix "/etc/desk/friend/deskd/lib/deskd/sessions" host.deskd-friend-sessions.serviceConfig.ExecCondition;
    }
    {
      what = "deskd starts no holder itself, and a switch restarts none of them";
      holds =
        host.deskd.environment.DESK_SHELLS == "unit"
        && lib.all (name: !host.${name}.restartIfChanged) names;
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
