{
  config,
  lib,
  ...
}:
let
  mu4eAccounts = lib.lists.sort (a: b: a.primary && !b.primary) (
    lib.lists.filter (a: a.enable && a.x-mu4e.enable) (
      lib.attrsets.attrValues config.accounts.email.accounts
    )
  );
  mu4eEnable = (builtins.length mu4eAccounts) > 0;

  elispString = builtins.toJSON;

  # A maildir path as mu4e sees it, relative to the maildir base path.
  mkMaildirPath = account: folder: "/${account.maildir.path}/${folder}";

  mkElispShortcut = (
    account: maildir:
    "(:maildir ${elispString (mkMaildirPath account maildir.folder)}"
    + " :name ${elispString "${account.address} - ${maildir.displayName}"}"
    + " :key ?${maildir.shortcutKey})"
  );

  mkElispContext = (
    account:
    let
      context = account.x-mu4e.context;
      maildirs = context.maildirs;
      path = folder: elispString (mkMaildirPath account folder);
      shortcuts = [
        maildirs.inbox
        maildirs.archive
        maildirs.sent
        maildirs.drafts
        maildirs.trash
        maildirs.junk
      ]
      ++ maildirs.extraMaildirs;
    in
    ''
      (:name ${elispString context.name}
       :maildir-prefix ${elispString "/${account.maildir.path}/"}
       :vars ((user-full-name . ${elispString account.realName})
              (user-mail-address . ${elispString account.address})
              (mu4e-sent-folder . ${path maildirs.sent.folder})
              (mu4e-drafts-folder . ${path maildirs.drafts.folder})
              (mu4e-trash-folder . ${path maildirs.trash.folder})
              (mu4e-refile-folder . ${path maildirs.archive.folder})
              (mu4e-maildir-shortcuts
               ${lib.strings.concatMapStringsSep "\n         " (mkElispShortcut account) shortcuts})
              (mu4e-sent-messages-behavior . ${context.mu4e-sent-messages-behavior})))
    ''
  );

  # defaults may contain folder, displayName and shortcutKey.
  # They are per-field defaults, so overriding folder keeps the other defaults.
  mkMaildirType = (
    defaults:
    lib.types.submodule (
      { config, ... }:
      {
        options = {
          folder = lib.mkOption (
            {
              type = lib.types.str;
            }
            // lib.attrsets.optionalAttrs (defaults ? folder) { default = defaults.folder; }
          );
          displayName = lib.mkOption {
            type = lib.types.str;
            default = defaults.displayName or config.folder;
          };
          shortcutKey = lib.mkOption {
            type = lib.types.strMatching "[[:alnum:]]";
            default = defaults.shortcutKey or (lib.strings.toLower (builtins.substring 0 1 config.folder));
          };
        };
      }
    )
  );

  mkMaildirsType = (
    account:
    let
      mkMaildirOption =
        defaults:
        lib.mkOption {
          type = mkMaildirType defaults;
          default = { };
        };
    in
    lib.types.submodule {
      options = {
        inbox = mkMaildirOption {
          folder = account.folders.inbox;
          displayName = "Inbox";
          shortcutKey = "i";
        };
        archive = mkMaildirOption {
          folder = "Archive";
          displayName = "Archive";
          shortcutKey = "a";
        };
        sent = mkMaildirOption {
          folder = account.folders.sent;
          displayName = "Sent";
          shortcutKey = "s";
        };
        drafts = mkMaildirOption {
          folder = account.folders.drafts;
          displayName = "Drafts";
          shortcutKey = "d";
        };
        trash = mkMaildirOption {
          folder = account.folders.trash;
          displayName = "Trash";
          shortcutKey = "t";
        };
        junk = mkMaildirOption {
          folder = "Junk";
          displayName = "Junk";
          shortcutKey = "j";
        };
        extraMaildirs = lib.mkOption {
          type = lib.types.listOf (mkMaildirType { });
          default = [ ];
        };
      };
    }
  );

  mkContextType = (
    account:
    lib.types.submodule {
      options = {
        name = lib.mkOption {
          type = lib.types.str;
        };
        maildirs = lib.mkOption {
          type = mkMaildirsType account;
          default = { };
        };
        # See https://www.djcbsoftware.nl/code/mu/mu4e/Sending-mail.html#Dealing-with-sent-messages
        mu4e-sent-messages-behavior = lib.mkOption {
          type = lib.types.enum [
            "delete"
            "sent"
          ];
          default = "sent";
        };
      };
    }
  );
in
{
  options = {
    accounts.email.accounts = lib.mkOption {
      type = lib.types.attrsOf (
        lib.types.submodule (
          { config, ... }:
          {
            options.x-mu4e = {
              enable = lib.mkEnableOption "x-mu4e";
              context = lib.mkOption {
                type = mkContextType config;
              };
            };
          }
        )
      );
    };
  };

  config = lib.mkIf mu4eEnable {
    home.packages = [
      config.programs.mu.package
    ];

    # When mu4e is enabled for an account,
    # exclude the account from being indexed by notmuch.
    programs.notmuch.settings = {
      new.ignore = lib.lists.map (account: account.maildir.path) mu4eAccounts;
    };

    # The backend of mu4e.
    # We do not enable it because
    # its activation script runs mu init without --support-ngrams.
    programs.mu.enable = false;
    home.sessionVariables.MUHOME = config.programs.mu.home;
    home.sessionVariables.MU_INIT_ARGS =
      let
        accounts = lib.lists.filter (a: a.enable && a.mu.enable) (
          lib.attrsets.attrValues config.accounts.email.accounts
        );
        addresses = lib.lists.map (a: a.address) accounts;
        aliases = lib.lists.map (alias: alias.address or alias) (
          lib.lists.flatten (lib.lists.map (a: a.aliases) accounts)
        );
        sortedAddresses = lib.lists.sort lib.lessThan (addresses ++ aliases);
        personalAddressArgs = lib.lists.map (addr: "--personal-address " + addr) sortedAddresses;
        staticArgs = [
          "--maildir \"${lib.escapeShellArg config.accounts.email.maildirBasePath}\""
          "--muhome \"${lib.escapeShellArg config.programs.mu.home}\""
          "--support-ngrams"
        ];
      in
      lib.strings.concatStringsSep " " (staticArgs ++ personalAddressArgs);
    home.activation.myMuInit = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      if [ ! -d "${lib.escapeShellArg config.programs.mu.home}" ]; then
        run ${lib.getExe config.programs.mu.package} init ${config.home.sessionVariables.MU_INIT_ARGS} $VERBOSE_ARG
      fi
    '';

    home.file.".emacs.d/user-lisp/init-mu4e-contexts.el".text = ''
      ;;; -*- lexical-binding: t; -*-

      (defvar my/email-accounts nil)

      (setq my/email-accounts
            '(
      ${lib.strings.concatMapStrings mkElispContext mu4eAccounts}))

      (provide 'init-mu4e-contexts)
    '';
  };
}
