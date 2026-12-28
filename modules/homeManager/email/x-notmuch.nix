{
  config,
  lib,
  ...
}:
let
  notmuchAccounts = lib.lists.filter (a: a.enable && a.notmuch.enable) (
    lib.attrsets.attrValues config.accounts.email.accounts
  );
  notmuchEnable = (builtins.length notmuchAccounts) > 0;
  lieerAccounts = lib.lists.filter (a: a.enable && a.lieer.enable) (
    lib.attrsets.attrValues config.accounts.email.accounts
  );
in
{
  config = lib.mkIf notmuchEnable {
    programs.notmuch.settings = {
      new.ignore = [ ".noindex" ];
    };

    # When notmuch is enabled for an account,
    # exclude the account from being indexed by mu.
    home.file = lib.attrsets.listToAttrs (
      lib.lists.map (account: {
        name = "${account.maildir.absPath}/.noindex";
        value = {
          text = "";
        };
      }) notmuchAccounts
    );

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
