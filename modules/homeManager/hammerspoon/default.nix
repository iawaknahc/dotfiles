{ pkgs, ... }:
{
  launchd.agents.hammerspoon = {
    enable = true;

    # When waitForNixStore is true,
    # the agent is shown as "sh" in Login Items & Extensions in Settings.
    waitForNixStore = true;
    config.RunAtLoad = true;
    config.KeepAlive = true;

    config.ProgramArguments = [
      "${pkgs.macos_os_log}/bin/macos_os_log"
      "hammerspoon"
      "${pkgs.hammerspoon}/Applications/Hammerspoon.app/Contents/MacOS/Hammerspoon"
    ];
  };

  home.packages = with pkgs; [
    hammerspoon
  ];
  home.file.".hammerspoon" = {
    source = ./hammerspoon;
    recursive = true;
  };
  home.file.".hammerspoon/Spoons/EmmyLua.spoon" = {
    source = "${pkgs.EmmyLua_spoon}/share/Spoons/EmmyLua.spoon";
    recursive = true; # This has to be recursive because this spoon writes to its own directory.
  };
}
