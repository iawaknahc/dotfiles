{ pkgs, config, ... }:
{
  home.packages = with pkgs; [ itsycal ];
  launchd.agents.itsycal = {
    enable = true;
    config = {
      Program = "${pkgs.macos_os_log}/bin/macos_os_log";
      ProgramArguments = [
        "itsycal"
        # Itsycal says it must reside in the Applications directory.
        # So we cannot use the .app from /nix/store.
        # See https://mowglii.com/itsycal/appfolder
        "${config.home.homeDirectory}/Applications/Home Manager Apps/Itsycal.app/Contents/MacOS/Itsycal"
      ];
      KeepAlive = true;
      RunAtLoad = true;
    };
  };
}
