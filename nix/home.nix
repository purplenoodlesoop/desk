self:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.desk;
in
{
  options.services.desk = {
    enable = lib.mkEnableOption "deskd, desk's backend, as a launchd user agent";
    package = lib.mkOption {
      type = lib.types.package;
      default = self.packages.${pkgs.stdenv.hostPlatform.system}.deskd;
      description = "The deskd package to run.";
    };
  };

  config = lib.mkIf cfg.enable {
    # deskd reads the owner's login-shell environment itself, so launchd's
    # minimal one is all it is started with.
    launchd.agents.deskd = {
      enable = true;
      config = {
        ProgramArguments = [ "${cfg.package}/bin/deskd" ];
        RunAtLoad = true;
        KeepAlive = true;
        ProcessType = "Interactive";
        StandardOutPath = "${config.home.homeDirectory}/Library/Logs/deskd.log";
        StandardErrorPath = "${config.home.homeDirectory}/Library/Logs/deskd.log";
      };
    };
  };
}
