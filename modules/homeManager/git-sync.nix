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
    lib.lists.map (name: {
      name = "git-sync-${name}";
      value = {
        enable = true;
        config = {
          Program = "${pkgs.macos_os_log}/bin/macos_os_log";
          ProgramArguments = [
            "git-sync-${name}"
            "${pkgs.watchexec}/bin/watchexec"
            "--quiet"
            # Run git-sync once when watchexec starts
            #"--postpone"
            "--shell=none"
            "--watch=${config.home.homeDirectory}/${name}"
            "--workdir=${config.home.homeDirectory}/${name}"
            "--debounce=3min"
            "--on-busy-update=queue"
            "--"
            "${pkgs.git-sync}/bin/git-sync"
            "-n"
            "-s"
            "sync"
          ];
          KeepAlive = true;
          RunAtLoad = true;
        };
      };
    }) repositoriesToSync
  );
}
