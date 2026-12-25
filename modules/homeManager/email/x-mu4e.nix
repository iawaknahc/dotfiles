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

  mkElispPlist = (
    account: ''
      '(:context-name "${account.x-mu4e.contextName}"
        :name "${account.realName}"
        :address "${account.address}"
        :flavor "${account.x-mu4e.flavor}")
    ''
  );
in
{
  options = {
    accounts.email.accounts = lib.mkOption {
      type = lib.types.attrsOf (
        lib.types.submodule {
          options.x-mu4e = {
            enable = lib.mkEnableOption "x-mu4e";
            flavor = lib.mkOption {
              type = lib.types.str;
            };
            contextName = lib.mkOption {
              type = lib.types.str;
            };
          };
        }
      );
    };
  };

  config = lib.mkIf mu4eEnable {
    home.packages = [
      config.programs.mu.package
    ];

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

      (setq my/email-accounts (list ${
        lib.strings.concatStrings (lib.lists.map (value: mkElispPlist value) mu4eAccounts)
      }))

      (provide 'init-mu4e-contexts)
    '';
  };
}
