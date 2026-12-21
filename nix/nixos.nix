self:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.desk;
  # A stable path to the installed deskd: a switch moves it and restarts
  # nothing; deskd sees the new one and restarts into it once no tab is busy.
  installed = "/etc/desk/deskd";
in
{
  options.services.desk = {
    enable = lib.mkEnableOption "deskd, desk's backend, as a system service other machines reach over island";
    package = lib.mkOption {
      type = lib.types.package;
      default = self.packages.${pkgs.stdenv.hostPlatform.system}.deskd;
      description = "The deskd package to run.";
    };
    user = lib.mkOption {
      type = lib.types.str;
      description = "The account deskd and its sessions run as; its login shell's environment is the sessions'.";
    };
    home = lib.mkOption {
      type = lib.types.str;
      default = "/var/lib/desk";
      description = "deskd's own state: its database, sockets and kept images.";
    };
    listen = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "10.66.0.2:7740";
      description = "The island address and port the app reaches deskd on (HTTP/2); programs use the next port (HTTP/1.1).";
    };
    peers = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "The island addresses deskd serves on `listen`; every other peer is refused.";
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

  config = lib.mkIf cfg.enable {
    environment.etc."desk/deskd".source = cfg.package;
    environment.etc."desk/agent-path".text = lib.concatStringsSep ":" (
      map (pkg: "${lib.getBin pkg}/bin") cfg.agents.packages
    );

    systemd.tmpfiles.rules = [ "d ${cfg.home} 0700 ${cfg.user} - -" ];

    systemd.services.deskd = {
      description = "deskd, desk's backend";
      wantedBy = [ "multi-user.target" ];
      after = [ "network-online.target" ];
      wants = [ "network-online.target" ];
      # deskd restarts itself into a newly installed one when idle.
      restartIfChanged = false;
      environment = {
        DESK_HOME = cfg.home;
        DESK_INSTALLED = installed;
        DESK_AGENT_PATH_FILE = "/etc/desk/agent-path";
        DESK_SESSION_ENV = builtins.toJSON cfg.sessionEnvironment;
        DESK_SESSION_SECRETS = builtins.toJSON cfg.sessionSecrets;
      }
      // lib.optionalAttrs (cfg.listen != null) {
        DESK_LISTEN = cfg.listen;
        DESK_PEERS = lib.concatStringsSep "," cfg.peers;
      }
      // lib.optionalAttrs (cfg.claude.configDir != null) {
        DESK_CLAUDE_CONFIG_DIR = cfg.claude.configDir;
      }
      // lib.optionalAttrs (cfg.claude.tokenFile != null) {
        DESK_CLAUDE_TOKEN_FILE = cfg.claude.tokenFile;
      };
      serviceConfig = {
        ExecStart = "${installed}/bin/deskd";
        User = cfg.user;
        Restart = "always";
        RestartSec = 5;
        KillMode = "control-group";
      };
    };
  };
}
