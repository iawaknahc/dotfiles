{
  pkgs,
  config,
  lib,
  ...
}:
let
  repositoriesToSync = [
    "org"
    "personal"
    "beancount"
  ];
in
{
  home.packages = with pkgs; [
    git-sync
    watchexec
  ];

  launchd.agents = lib.attrsets.listToAttrs (
    lib.lists.map (directoryName: {
      name = "git-sync-${directoryName}";
      value = {
        enable = true;

        # When waitForNixStore is true,
        # the agent is shown as "sh" in Login Items & Extensions in Settings.
        waitForNixStore = true;
        config.RunAtLoad = true;
        config.KeepAlive = true;

        config.ProgramArguments = [
          "${pkgs.macos_os_log}/bin/macos_os_log"
          "git-sync-${directoryName}"
          "${pkgs.watchexec}/bin/watchexec"
          "--quiet"
          # Run git-sync once when watchexec starts
          #"--postpone"
          "--shell=none"
          "--watch=${config.home.homeDirectory}/${directoryName}"
          "--workdir=${config.home.homeDirectory}/${directoryName}"
          "--debounce=3min"
          "--on-busy-update=queue"
          "--"
          "${pkgs.git-sync}/bin/git-sync"
          "-n"
          "-s"
          "sync"
        ];
      };
    }) repositoriesToSync
  );
}
