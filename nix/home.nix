own:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.desk;
  # A stable place for the installed deskd and its agents' PATH. launchd runs
  # deskd through it, so a new generation leaves the agent's definition as it
  # was and launchd does not restart deskd; deskd is told, sees the link lead to
  # a newer deskd and restarts into it while Claude works on.
  installed = "${config.xdg.dataHome}/desk/deskd";
  agentPathFile = "${config.xdg.dataHome}/desk/agent-path";
  agentPath = lib.concatStringsSep ":" (
    map (pkg: "${lib.getBin pkg}/bin") cfg.agents.packages
    ++ [
      "${config.home.profileDirectory}/bin"
      "/etc/profiles/per-user/${config.home.username}/bin"
      "${config.home.homeDirectory}/.local/bin"
    ]
  );
in
{
  options.services.desk = {
    enable = lib.mkEnableOption "deskd, desk's backend, as a launchd user agent";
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
    listen = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "192.0.2.41:7740";
      description = "The island address and port other machines reach deskd on (HTTP/2); programs use the next port (HTTP/1.1).";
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
    machines = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = { };
      example = {
        forge = "192.0.2.2:7740";
        "work Mac" = "192.0.2.41:7740";
      };
      description = "Other machines' deskd the app connects to over island, by name, as host:port. This Mac's own deskd is always the first.";
    };
    sessionEnvironment = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = { };
      example = {
        AGENTBOARD_URL = "https://board.example";
      };
      description = "Variables every session gets on top of the login shell's (a program's own settings and tools, say). Names the subscription gate removes are never let in.";
    };
    sessionSecrets = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = { };
      example = {
        AGENTBOARD_KEY = "/Users/me/.config/board.key";
      };
      description = "Variables every session gets, each read by deskd from the file named, never put in the agent's definition or an argument.";
    };
    agents.packages = lib.mkOption {
      type = lib.types.listOf lib.types.package;
      default = [ ];
      example = lib.literalExpression "[ pkgs.opencode ]";
      description = ''
        ACP coding agents deskd can run in agent tabs. Their bin directories,
        the home-manager profile and ~/.local/bin are searched for an agent's
        command after the login shell's PATH.
      '';
    };
  };

  config = lib.mkMerge [
    {
      warnings = lib.optional (
        cfg.backend != null
      ) "services.desk.backend says nothing any more, since there is one backend: take it out.";
    }
    (lib.mkIf (cfg.machines != { }) {
      xdg.configFile."desk/machines.json".text = builtins.toJSON cfg.machines;
    })
    (lib.mkIf cfg.enable {
      # Take over the old store link before linkGeneration cleans obsolete links.
      # Once it points outside the store, Home Manager leaves it alone.
      home.activation.deskdPackage = lib.hm.dag.entryBetween [ "linkGeneration" ] [ "writeBoundary" ] ''
        run /usr/bin/env DESK_INSTALLED=${lib.escapeShellArg installed} ${cfg.package}/bin/deskd install
      '';
      xdg.dataFile."desk/agent-path".text = agentPath;

      # When the agent's definition changes, home-manager unloads it and loads
      # the new one; a deskd still shutting down makes that load fail and
      # leaves deskd stopped. So after the agents are set up, deskd is loaded
      # again if it is not.
      home.activation.deskdLoaded = lib.hm.dag.entryAfter [ "setupLaunchAgents" ] ''
        label=org.nix-community.home.deskd
        domain="gui/$(/usr/bin/id -u)"
        plist="${config.home.homeDirectory}/Library/LaunchAgents/$label.plist"
        for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15; do
          /bin/launchctl print "$domain/$label" >/dev/null 2>&1 && break
          run /bin/launchctl bootstrap "$domain" "$plist" 2>/dev/null || sleep 2
        done
      '';

      # The deskd that runs looks where the link leads now. When none runs, or
      # one from before this, there is nobody to tell.
      home.activation.deskdInstalled = lib.hm.dag.entryAfter [ "deskdLoaded" ] ''
        run ${installed}/bin/deskd installed 2>/dev/null || true
      '';

      # deskd reads the owner's login-shell environment itself, so launchd's
      # minimal one is all it is started with.
      launchd.agents.deskd = {
        enable = true;
        config = {
          ProgramArguments = [ "${installed}/bin/deskd" ];
          RunAtLoad = true;
          KeepAlive = true;
          ProcessType = "Interactive";
          EnvironmentVariables = {
            DESK_INSTALLED = installed;
            DESK_AGENT_PATH_FILE = agentPathFile;
          }
          // lib.optionalAttrs (cfg.listen != null) {
            DESK_LISTEN = cfg.listen;
            DESK_PEERS = lib.concatStringsSep "," cfg.peers;
          }
          // lib.optionalAttrs (cfg.devices != null) {
            DESK_DEVICES = builtins.toJSON cfg.devices;
          }
          // lib.optionalAttrs (cfg.sessionEnvironment != { }) {
            DESK_SESSION_ENV = builtins.toJSON cfg.sessionEnvironment;
          }
          // lib.optionalAttrs (cfg.sessionSecrets != { }) {
            DESK_SESSION_SECRETS = builtins.toJSON cfg.sessionSecrets;
          };
          StandardOutPath = "${config.home.homeDirectory}/Library/Logs/deskd.log";
          StandardErrorPath = "${config.home.homeDirectory}/Library/Logs/deskd.log";
        };
      };
    })
  ];
}
