{ pkgs, config, ... }:
{
  home.packages = with pkgs; [ itsycal ];
  launchd.agents.itsycal = {
    enable = true;

    # When waitForNixStore is true,
    # the agent is shown as "sh" in Login Items & Extensions in Settings.
    waitForNixStore = true;
    config.RunAtLoad = true;
    config.KeepAlive = true;

    config.ProgramArguments = [
      "${pkgs.macos_os_log}/bin/macos_os_log"
      "itsycal"
      # Itsycal says it must reside in the Applications directory.
      # So we cannot use the .app from /nix/store.
      # See https://mowglii.com/itsycal/appfolder
      "${config.home.homeDirectory}/Applications/Home Manager Apps/Itsycal.app/Contents/MacOS/Itsycal"
    ];
  };
}
