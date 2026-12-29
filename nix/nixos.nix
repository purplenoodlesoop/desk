own:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.desk;

  # What every deskd on the machine is given. `services.desk` itself is one
  # such deskd (the unit `deskd`); `services.desk.instances.<name>` adds more,
  # each `deskd-<name>` with its own account, state, sockets and listener.
  instanceOptions = home: {
    # There were two backends once.
    backend = lib.mkOption {
      type = lib.types.nullOr (lib.types.enum [ "kelp" ]);
      default = null;
      visible = false;
    };
    package = lib.mkOption {
      type = lib.types.package;
      default = (own pkgs).deskd;
      defaultText = lib.literalMD "that of this flake";
      description = "The deskd package to run.";
    };
    user = lib.mkOption {
      type = lib.types.str;
      description = "The account deskd and its sessions run as; its login shell's environment is the sessions'.";
    };
    home = lib.mkOption {
      type = lib.types.str;
      default = home;
      description = "deskd's own state: its database, sockets (`deskd.sock`, `deskd-http.sock`) and kept images.";
    };
    listen = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "192.0.2.2:7740";
      description = "The island address and port the app reaches deskd on (HTTP/2); programs use the next port (HTTP/1.1).";
    };
    peers = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "The island addresses deskd serves on `listen`; every other peer is refused.";
    };
    devices = lib.mkOption {
      type = lib.types.nullOr (lib.types.attrsOf (lib.types.strMatching "[0-9a-f]{64}"));
      default = null;
      example = {
        phone = "c0ff…";
      };
      description = ''
        The devices let in, by name, each with the fingerprint of its key for
        this deskd: `deskd fingerprint <host:port>` prints it on that device,
        and the phone copies it from its Machines screen. A fingerprint is no
        secret. Without a list whoever is at one of the `peers` is let in,
        any program and account there; that is for the change-over alone.
      '';
    };
    claude = {
      configDir = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "Claude Code's config directory for deskd's sessions (CLAUDE_CONFIG_DIR).";
      };
      tokenFile = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "A file holding a subscription token from `claude setup-token`, read by deskd, never passed in an argument.";
      };
    };
    sessionEnvironment = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = { };
      description = "Variables every session gets on top of the login shell's (a program's own settings and tools, say). Names the subscription gate removes are never let in.";
    };
    sessionSecrets = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = { };
      description = "Variables every session gets, each read by deskd from the file named, never put in a unit or an argument.";
    };
    agents.packages = lib.mkOption {
      type = lib.types.listOf lib.types.package;
      default = [ ];
      description = "ACP coding agents deskd can run in agent tabs.";
    };
  };

  # Every deskd to run here, by unit: the owner's when enabled, then each
  # instance. Each has a stable path to its installed package under
  # /etc/<etc> (a switch moves it and restarts nothing; deskd is told, sees the
  # new one and restarts into it while Claude works on) and its agents' PATH.
  running =
    lib.optional cfg.enable {
      unit = "deskd";
      etc = "desk";
      instance = cfg;
    }
    ++ lib.mapAttrsToList (name: instance: {
      unit = "deskd-${name}";
      etc = "desk/${name}";
      inherit instance;
    }) cfg.instances;

  serviceOf =
    {
      unit,
      etc,
      instance,
    }:
    {
      description = "deskd, desk's backend${lib.optionalString (unit != "deskd") " (${unit})"}";
      wantedBy = [ "multi-user.target" ];
      after = [ "network-online.target" ];
      wants = [ "network-online.target" ];
      # deskd restarts itself into a newly installed one when idle.
      restartIfChanged = false;
      environment = {
        DESK_HOME = instance.home;
        DESK_INSTALLED = "/etc/${etc}/deskd";
        # The shells are held by a unit of their own; deskd starts none.
        DESK_SHELLS = "unit";
        # Says when an address of the machine changes.
        DESK_ADDRESS_NEWS = "${pkgs.iproute2}/bin/ip monitor address";
        DESK_AGENT_PATH_FILE = "/etc/${etc}/agent-path";
        DESK_SESSION_ENV = builtins.toJSON instance.sessionEnvironment;
        DESK_SESSION_SECRETS = builtins.toJSON instance.sessionSecrets;
      }
      // lib.optionalAttrs (instance.listen != null) {
        DESK_LISTEN = instance.listen;
        DESK_PEERS = lib.concatStringsSep "," instance.peers;
      }
      // lib.optionalAttrs (instance.devices != null) {
        DESK_DEVICES = builtins.toJSON instance.devices;
      }
      // lib.optionalAttrs (instance.claude.configDir != null) {
        DESK_CLAUDE_CONFIG_DIR = instance.claude.configDir;
      }
      // lib.optionalAttrs (instance.claude.tokenFile != null) {
        DESK_CLAUDE_TOKEN_FILE = instance.claude.tokenFile;
      };
      serviceConfig = {
        ExecStart = "/etc/${etc}/deskd/bin/deskd";
        User = instance.user;
        Restart = "always";
        RestartSec = 5;
        KillMode = "control-group";
      };
    };

  # The shells of a deskd's tabs, and its Claude sessions, held
  # beside it so they run on through its restarts: stopping deskd's unit ends
  # everything deskd itself started. It runs exactly as its deskd does,
  # whatever the host adds to that unit (an account, a slice, what it may not
  # reach): neither a shell nor a session is ever less confined than the deskd
  # it belongs to.
  holderOf =
    what: arguments:
    {
      unit,
      etc,
      instance,
    }:
    let
      deskd = config.systemd.services.${unit};
    in
    {
      description = "desk-shells, the ${what} of ${unit}'s tabs";
      wantedBy = [
        "multi-user.target"
        "${unit}.service"
      ];
      before = [ "${unit}.service" ];
      inherit (deskd)
        after
        wants
        requires
        ;
      # It takes a newly installed version by itself once it holds nothing.
      restartIfChanged = false;
      environment = {
        DESK_HOME = instance.home;
        DESK_INSTALLED = "/etc/${etc}/deskd";
      };
      serviceConfig = deskd.serviceConfig // {
        ExecStart = "/etc/${etc}/deskd/bin/desk-shells${arguments}";
      };
    };

  # Tells deskd that another one may be installed: a switch starts this again when the package is another.
  installedOf =
    {
      unit,
      instance,
      ...
    }:
    {
      description = "Tell ${unit} which deskd is installed";
      wantedBy = [ "multi-user.target" ];
      after = [ "${unit}.service" ];
      environment.DESK_HOME = instance.home;
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        User = instance.user;
        # Nobody is there to be told when deskd has only just started.
        ExecStart = "-${instance.package}/bin/deskd installed";
      };
    };
in
{
  options.services.desk = instanceOptions "/var/lib/desk" // {
    enable = lib.mkEnableOption "deskd, desk's backend, as a system service other machines reach over island";
    instances = lib.mkOption {
      default = { };
      example = lib.literalExpression ''
        {
          cuca = {
            user = "cuca";
            listen = "192.0.2.2:7742";
            peers = [ "192.0.2.40" ];
          };
        }
      '';
      description = ''
        More deskd on this machine, each for its own person or program: the
        unit `deskd-<name>`, its own account, state and sockets under its
        `home` (default `/var/lib/desk-<name>`), its own listener and peers.
        Every instance listed runs.
      '';
      type = lib.types.attrsOf (
        lib.types.submodule (
          { name, ... }:
          {
            options = instanceOptions "/var/lib/desk-${name}";
          }
        )
      );
    };
  };

  config = {
    warnings = lib.optional (lib.any (
      each: each.instance.backend != null
    ) running) "services.desk.backend says nothing any more, since there is one backend: take it out.";

    environment.etc = lib.mkMerge (
      map (each: {
        "${each.etc}/deskd".source = each.instance.package;
        "${each.etc}/agent-path".text = lib.concatStringsSep ":" (
          map (pkg: "${lib.getBin pkg}/bin") each.instance.agents.packages
        );
      }) running
    );

    systemd.tmpfiles.rules = map (
      each: "d ${each.instance.home} 0700 ${each.instance.user} - -"
    ) running;

    systemd.services = lib.listToAttrs (
      lib.concatMap (each: [
        (lib.nameValuePair each.unit (serviceOf each))
        (lib.nameValuePair "${each.unit}-installed" (installedOf each))
        (lib.nameValuePair "${each.unit}-shells" (holderOf "shells" "" each))
        (lib.nameValuePair "${each.unit}-sessions" (
          # A switch back to a deskd that holds no sessions takes this unit out.
          # It stays until deskd hands over, which ends the sessions, and does
          # not come back with a package that holds none.
          lib.recursiveUpdate (holderOf "Claude sessions" " sessions" each) {
            unitConfig.X-StopOnRemoval = false;
            serviceConfig.ExecCondition = "${pkgs.coreutils}/bin/test -e /etc/${each.etc}/deskd/lib/deskd/sessions";
          }
        ))
      ]) running
    );
  };
}
