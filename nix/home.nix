self:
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
  # was and launchd does not restart deskd; deskd sees the link lead to a
  # newer deskd and restarts into it once no tab is busy.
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
    package = lib.mkOption {
      type = lib.types.package;
      default = self.packages.${pkgs.stdenv.hostPlatform.system}.deskd;
      description = "The deskd package to run.";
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

  config = lib.mkIf cfg.enable {
    xdg.dataFile."desk/deskd".source = cfg.package;
    xdg.dataFile."desk/agent-path".text = agentPath;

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
        };
        StandardOutPath = "${config.home.homeDirectory}/Library/Logs/deskd.log";
        StandardErrorPath = "${config.home.homeDirectory}/Library/Logs/deskd.log";
      };
    };
  };
}
