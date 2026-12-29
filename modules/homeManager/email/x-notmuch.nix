{
  config,
  lib,
  pkgs,
  ...
}:
let
  # The only way to turn on n-grams in notmuch is by setting XAPIAN_CJK_NGRAM.
  notmuchPackage = pkgs.notmuch.overrideAttrs (prev: {
    nativeBuildInputs = (prev.nativeBuildInputs or [ ]) ++ [ pkgs.makeWrapper ];
    postFixup = (prev.postFixup or "") + ''
      wrapProgram "$out/bin/notmuch" --set XAPIAN_CJK_NGRAM 1
    '';
  });
  lieerPackage = pkgs.lieer.overrideAttrs (prev: {
    nativeBuildInputs = (prev.nativeBuildInputs or [ ]) ++ [ pkgs.makeWrapper ];
    postFixup = (prev.postFixup or "") + ''
      wrapProgram "$out/bin/gmi" --set XAPIAN_CJK_NGRAM 1
    '';
  });

  notmuchAccounts = lib.lists.filter (a: a.enable && a.notmuch.enable) (
    lib.attrsets.attrValues config.accounts.email.accounts
  );
  notmuchEnable = (builtins.length notmuchAccounts) > 0;
  lieerAccounts = lib.lists.filter (a: a.enable && a.lieer.enable) (
    lib.attrsets.attrValues config.accounts.email.accounts
  );
  lieerEnable = (builtins.length lieerAccounts) > 0;
in
{
  config = lib.mkIf notmuchEnable {
    programs.notmuch.package = notmuchPackage;
    programs.lieer.package = lieerPackage;

    programs.notmuch.settings = {
      new.ignore = [ ".noindex" ];
    };
    programs.notmuch.hooks.preNew = lib.mkIf lieerEnable (
      ''
        set -e
      ''
      + lib.strings.concatMapStringsSep "\n" (
        account:
        "${lib.getExe' config.programs.lieer.package "gmi"} sync -C ${lib.escapeShellArg account.maildir.absPath}"
      ) lieerAccounts
    );

    launchd.agents.notmuch-new = {
      enable = true;
      config = {
        Program = "${pkgs.macos_os_log}/bin/macos_os_log";
        ProgramArguments = [
          "notmuch"
          (lib.getExe' config.programs.notmuch.package "notmuch")
          "new"
        ];
        StartInterval = 300;
        RunAtLoad = true;
      };
    };

    # When notmuch is enabled for an account,
    # exclude the account from being indexed by mu.
    home.file = lib.mkMerge [
      (lib.attrsets.listToAttrs (
        lib.lists.map (account: {
          name = "${account.maildir.absPath}/.noindex";
          value = {
            text = "";
          };
        }) notmuchAccounts
      ))
      {
        "${config.accounts.email.maildirBasePath}/notmuch-drafts/.noindex".text = "";
      }
    ];

    # When programs.lieer.enable is true,
    # only the .gmailieer.json is generated.
    # gmi auth expects the directories are created as well.
    # So we create them here.
    home.activation.createLieerMaildir = lib.mkIf (lieerAccounts != [ ]) (
      lib.hm.dag.entryBetween [ "linkGeneration" ] [ "writeBoundary" ] ''
        run mkdir -m700 -p $VERBOSE_ARG ${
          lib.concatMapStringsSep " " (
            a:
            lib.concatMapStringsSep " " (d: lib.escapeShellArg "${a.maildir.absPath}/mail/${d}") [
              "cur"
              "new"
              "tmp"
            ]
          ) lieerAccounts
        }
      ''
    );
  };
}
