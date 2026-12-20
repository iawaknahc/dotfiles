{
  pkgs,
  config,
  lib,
  ...
}:
let
  enabledEmailAccounts = lib.attrsets.filterAttrs (name: value: value.enable) config.email.accounts;
  # The primary is the first element.
  enabledEmailAccountsList = lib.lists.sort (a: b: a.primary) (
    lib.attrsets.mapAttrsToList (name: value: value) enabledEmailAccounts
  );

  mkDavMailLaunchdAgentName =
    address: "${builtins.replaceStrings [ "@" "." "+" ] [ "_at_" "_dot_" "_plus_" ] address}_davmail";

  mkMaildirShortcuts =
    flavor: address:
    if flavor == "gmail.com" then
      lib.strings.concatLines [
        ''(:maildir "/${address}/Inbox" :name "${address} - Inbox" :key ?i)''
        ''(:maildir "/${address}/[Gmail]/All Mail" :name "${address} - Archive" :key ?a)''
        ''(:maildir "/${address}/[Gmail]/Sent Mail" :name "${address} - Sent" :key ?s)''
        ''(:maildir "/${address}/[Gmail]/Drafts" :name "${address} - Drafts" :key ?d)''
        ''(:maildir "/${address}/[Gmail]/Trash" :name "${address} - Trash" :key ?t)''
        ''(:maildir "/${address}/[Gmail]/Spam" :name "${address} - Junk" :key ?j)''
      ]
    else if flavor == "netvigator.com" then
      lib.strings.concatLines [
        ''(:maildir "/${address}/Inbox" :name "${address} - Inbox" :key ?i)''
        ''(:maildir "/${address}/Archive" :name "${address} - Archive" :key ?a)''
        ''(:maildir "/${address}/Sent" :name "${address} - Sent" :key ?s)''
        ''(:maildir "/${address}/Drafts" :name "${address} - Drafts" :key ?d)''
        ''(:maildir "/${address}/Trash" :name "${address} - Trash" :key ?t)''
        ''(:maildir "/${address}/Junk" :name "${address} - Junk" :key ?j)''
      ]
    else if flavor == "davmail" then
      lib.strings.concatLines [
        ''(:maildir "/${address}/Inbox" :name "${address} - Inbox" :key ?i)''
        ''(:maildir "/${address}/Archive" :name "${address} - Archive" :key ?a)''
        ''(:maildir "/${address}/Sent" :name "${address} - Sent" :key ?s)''
        ''(:maildir "/${address}/Drafts" :name "${address} - Drafts" :key ?d)''
        ''(:maildir "/${address}/Trash" :name "${address} - Trash" :key ?t)''
        ''(:maildir "/${address}/Junk" :name "${address} - Junk" :key ?j)''
        ''(:maildir "/${address}/Conversation History" :name "${address} - Conversation History" :key ?h)''
      ]
    else
      "";

  folderFor =
    flavor: address: folder:
    if flavor == "gmail.com" then
      if folder == "sent" then
        "/${address}/[Gmail]/Sent Mail"
      else if folder == "drafts" then
        "/${address}/[Gmail]/Drafts"
      else if folder == "trash" then
        "/${address}/[Gmail]/Trash"
      else if folder == "refile" then
        "/${address}/[Gmail]/All Mail"
      else
        throw "unknown folder"
    else if flavor == "netvigator.com" then
      if folder == "sent" then
        "/${address}/Sent"
      else if folder == "drafts" then
        "/${address}/Drafts"
      else if folder == "trash" then
        "/${address}/Trash"
      else if folder == "refile" then
        "/${address}/Archive"
      else
        throw "unknown folder"
    else if flavor == "davmail" then
      if folder == "sent" then
        "/${address}/Sent"
      else if folder == "drafts" then
        "/${address}/Drafts"
      else if folder == "trash" then
        "/${address}/Trash"
      else if folder == "refile" then
        "/${address}/Archive"
      else
        throw "unknown folder"
    else
      throw "unknown flavor";

  # See https://www.djcbsoftware.nl/code/mu/mu4e/Sending-mail.html#Dealing-with-sent-messages
  sentMessagesBehavior = flavor: if flavor == "gmail.com" then "delete" else "sent";

  mkMu4eContext = (
    account:
    let
      f = folderFor account.flavor account.address;
    in
    ''
      (make-mu4e-context
        :name "${account.mu4eContextName}"
        :vars '((user-full-name . "${account.realName}")
                (user-mail-address . "${account.address}")
                (mu4e-sent-folder . "${f "sent"}")
                (mu4e-drafts-folder . "${f "drafts"}")
                (mu4e-trash-folder . "${f "trash"}")
                (mu4e-refile-folder . "${f "refile"}")
                (mu4e-maildir-shortcuts . (${mkMaildirShortcuts account.flavor account.address}))
                (mu4e-sent-messages-behavior . ${sentMessagesBehavior account.flavor})
                ))
    ''
  );
in
{
  options = {
    email.enable = lib.mkEnableOption "email";
    email.accounts = lib.mkOption {
      type = lib.types.attrsOf (
        lib.types.submodule (
          { name, ... }: {
            config = {
              inherit name;
              address = name;
            };
            options = {
              name = lib.mkOption {
                type = lib.types.str;
                readOnly = true;
              };
              address = lib.mkOption {
                type = lib.types.str;
                readOnly = true;
              };

              enable = lib.mkOption {
                type = lib.types.bool;
                default = true;
              };

              primary = lib.mkOption {
                type = lib.types.bool;
                default = false;
              };

              flavor = lib.mkOption {
                type = lib.types.enum [
                  "gmail.com"
                  "netvigator.com"
                  "davmail"
                ];
              };

              realName = lib.mkOption {
                type = lib.types.str;
              };

              mu4eContextName = lib.mkOption {
                type = lib.types.str;
              };

              sopsClientID = lib.mkOption {
                type = lib.types.str;
              };
              sopsClientSecret = lib.mkOption {
                type = lib.types.str;
              };

              sopsPassword = lib.mkOption {
                type = lib.types.str;
              };

              loginURL = lib.mkOption {
                type = lib.types.str;
              };
              redirectURI = lib.mkOption {
                type = lib.types.str;
              };
              tenant = lib.mkOption {
                type = lib.types.str;
              };
              caldavPort = lib.mkOption {
                type = lib.types.int;
              };
              imapPort = lib.mkOption {
                type = lib.types.int;
              };
              ldapPort = lib.mkOption {
                type = lib.types.int;
              };
              popPort = lib.mkOption {
                type = lib.types.int;
              };
              smtpPort = lib.mkOption {
                type = lib.types.int;
              };
            };
          }
        )
      );
    };
  };

  config = lib.mkIf config.email.enable {
    home.packages = with pkgs; [
      pizauth
      davmail
      config.programs.mu.package
    ];

    nixpkgs.overlays = [
      (final: prev: {
        # XOAUTH2 is not enabled by default.
        isync = prev.isync.override {
          withCyrusSaslXoauth2 = true;
        };
      })
    ];

    # This program synchronize emails with a remote server.
    programs.mbsync.enable = true; # The configuration of this program is at ~/.config/isyncrc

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

    # This program sends emails.
    # In particular, it also provides the executable `sendmail` which Emacs can use.
    programs.msmtp.enable = true; # The configuration of this program is at ~/.config/msmtp/config

    sops.secrets = lib.attrsets.concatMapAttrs (
      name: value:
      if value.flavor == "gmail.com" then
        {
          "${value.sopsClientID}" = { };
          "${value.sopsClientSecret}" = { };
        }
      else if value.flavor == "netvigator.com" then
        {
          "${value.sopsPassword}" = { };
        }
      else if value.flavor == "davmail" then
        {
          "${value.sopsClientID}" = { };
        }
      else
        { }
    ) enabledEmailAccounts;

    sops.templates =
      lib.attrsets.concatMapAttrs (
        name: value:
        if value.flavor == "davmail" then
          {
            "${name}/davmail.properties" = {

              mode = "0700";
              path = "${config.xdg.configHome}/davmail/${name}/davmail.properties";
              # Since davmail 7.1.0, more special mailbox uses short name.
              # See https://github.com/mguessan/davmail/commit/87e37819648f1d9e210762d3c4c635887338e5ed
              content = ''
                davmail.server=true
                davmail.disableUpdateCheck=true
                davmail.allowRemote=false
                davmail.bindAddress=127.0.0.1
                davmail.exitOnBindFailed=true

                davmail.mode=O365Graph
                davmail.authentication=O365Manual
                davmail.loginUrl=${value.loginURL}
                davmail.enableGraph=true
                davmail.enableOidc=true
                davmail.oauth.persistToken=true
                davmail.oauth.tokenFilePath=${config.xdg.stateHome}/davmail/${name}/oauth-tokens.properties
                davmail.oauth.clientId=${config.sops.placeholder."${value.sopsClientID}"}
                davmail.oauth.redirectUri=${value.redirectURI}
                davmail.oauth.tenantId=${value.tenant}

                davmail.caldavPort=${toString value.caldavPort}
                davmail.imapPort=${toString value.imapPort}
                davmail.ldapPort=${toString value.ldapPort}
                davmail.popPort=${toString value.popPort}
                davmail.smtpPort=${toString value.smtpPort}
                davmail.ssl.nosecurecaldav=true
                davmail.ssl.nosecureimap=true
                davmail.ssl.nosecureldap=true
                davmail.ssl.nosecurepop=true
                davmail.ssl.nosecuresmtp=true

                # Set it back to false
                # https://github.com/mguessan/davmail/blob/6.8.0/src/java/davmail/Settings.java#L249
                davmail.imapAutoExpunge=false

                davmail.logFilePath=/dev/stderr
                log4j.logger.davmail=INFO
                log4j.logger.httpclient.wire=WARN
                log4j.logger.httpclient=WARN
                log4j.rootLogger=INFO
              '';
            };
          }
        else
          { }
      ) enabledEmailAccounts
      // {
        # It is required to specify a fixed port because some OAuth providers like Azure, require static redirect URI.
        #
        # When pizauth is run by launchd, it cannot invoke hammerspoon to create notification.
        # So I did not set `auth_notify_cmd` or `error_notify_cmd`.
        "pizauth.conf" = {
          mode = "0700";
          path = "${config.xdg.configHome}/pizauth.conf";
          content = ''
            http_listen = "127.0.0.1:8001";
            https_listen = "127.0.0.1:8002";
            auth_notify_cmd = "${pkgs.hammerspoon}/bin/hs -c \"hs.notify.new(function() hs.urlevent.openURL(_cli._args[6]) end, { title = _cli._args[5] }):send()\" -- $PIZAUTH_ACCOUNT $PIZAUTH_URL";
            auth_notify_interval = 1m;
            error_notify_cmd = "${pkgs.hammerspoon}/bin/hs -c \"hs.notify.new({ title = _cli._args[5], subTitle = _cli._args[6] }):send()\" -- $PIZAUTH_ACCOUNT $PIZAUTH_MSG";
          ''
          + lib.strings.concatStrings (
            lib.attrsets.mapAttrsToList (
              name: value:
              if value.flavor == "gmail.com" then
                ''
                  account "${name}" {
                    auth_uri = "https://accounts.google.com/o/oauth2/auth";
                    auth_uri_fields = {"login_hint": "${name}"};
                    token_uri = "https://oauth2.googleapis.com/token";
                    scopes = ["https://mail.google.com/"];
                    client_id = "${config.sops.placeholder."${value.sopsClientID}"}";
                    client_secret = "${config.sops.placeholder."${value.sopsClientSecret}"}";
                    redirect_uri = "http://localhost:8001/";
                  }

                ''
              else
                ""
            ) enabledEmailAccounts
          );
        };
      };

    launchd.agents =
      lib.attrsets.concatMapAttrs (
        name: value:
        if value.flavor == "davmail" then
          {
            "${mkDavMailLaunchdAgentName name}" = {
              enable = true;
              config = {
                Program = "${pkgs.davmail}/bin/davmail";
                ProgramArguments = [
                  # Ensure DavMail always run in server mode even the configuration file
                  # cannot be loaded.
                  "-server"
                  "${config.xdg.configHome}/davmail/${name}/davmail.properties"
                ];
                KeepAlive = true;
                RunAtLoad = true;
                StandardOutPath = "${config.xdg.stateHome}/davmail/${name}/davmail.stdout";
                StandardErrorPath = "${config.xdg.stateHome}/davmail/${name}/davmail.stderr";
              };
            };
          }
        else
          { }
      ) enabledEmailAccounts
      // {
        pizauth = {
          enable = true;
          config = {
            Program = "${pkgs.pizauth}/bin/pizauth";
            ProgramArguments = [
              "server"
              "-d" # Do not daemonize.
              "-vvvv" # Enable most verbose logging.
              "-c" # Give an explicit path to the configuration so that XDG_* or HOME is not required.
              "${config.sops.templates."pizauth.conf".path}"
            ];
            EnvironmentVariables = {
              # According to `man pizauth.conf`, pizauth reads SHELL to determine which shell to use.
              SHELL = "${pkgs.bash}/bin/bash";
            };
            KeepAlive = true;
            RunAtLoad = true;
            StandardOutPath = "/tmp/pizauth.stdout";
            StandardErrorPath = "/tmp/pizauth.stderr";
          };
        };
      };

    # I used to restart pizauth on every switch.
    # This is necessary because pizauth is configured to read a configuration file generated by sops-nix.
    # The path to the configuration file is static so pizauth never restarts.
    # When the configuration file becomes stale, as a result of updating flake.lock followed by a Nix GC,
    # pizauth will reference a gone binary.
    # This is a problem because it stop prompting me to log in.
    #
    # However, restarting pizauth will cause it to forget the refresh token.
    # This means I have to sign in again whenever there is a switch.
    # home.activation.reloadPizauth = lib.hm.dag.entryAfter [ "writeBoundary" "sops-nix" ] ''
    #   set -eu
    #   LABEL="org.nix-community.home.pizauth"
    #   if /bin/launchctl list "$LABEL" >/dev/null 2>&1; then
    #       run /bin/launchctl kickstart -k "gui/$(id -u)/$LABEL"
    #   else
    #       run /bin/launchctl bootstrap "gui/$(id -u)" "${config.home.homeDirectory}/Library/LaunchAgents/$LABEL.plist"
    #   fi
    # '';

    accounts.email.accounts = lib.attrsets.mapAttrs (
      name: value:
      lib.mkMerge [
        (lib.mkIf (value.flavor == "gmail.com") {
          flavor = "gmail.com";
          passwordCommand = "${pkgs.pizauth}/bin/pizauth show ${name}";
          mbsync.extraConfig.account = {
            AuthMechs = "XOAUTH2";
          };
          msmtp.extraConfig = {
            auth = "xoauth2";
          };
        })

        (lib.mkIf (value.flavor == "netvigator.com") {
          flavor = "plain";
          userName = name;
          passwordCommand = "cat ${config.sops.defaultSymlinkPath}/${value.sopsPassword}";
          imap.host = "imap.netvigator.com";
          imap.port = 993;
          imap.tls.enable = true;
          smtp.host = "smtp.netvigator.com";
          smtp.port = 465;
          smtp.tls.enable = true;
        })

        (lib.mkIf (value.flavor == "davmail") {
          flavor = "plain";
          userName = name;
          # The password command is expected to print something, otherwise, mbsync will skip the account.
          passwordCommand = "printf unimportant";
          mbsync.extraConfig.account = {
            # mbsync requires explictitly enabled LOGIN because TLS is not used.
            AuthMechs = "LOGIN";
          };
          # The host has to be 127.0.0.1, not localhost.
          # Otherwise, mbsync will try to connect via ::1, which davmail does not listen on.
          imap.host = "127.0.0.1";
          imap.port = value.imapPort;
          imap.tls.enable = false;
          # The host has to be 127.0.0.1, not localhost.
          # Otherwise, mbsync will try to connect via ::1, which davmail does not listen on.
          smtp.host = "127.0.0.1";
          smtp.port = value.smtpPort;
          smtp.tls.enable = false;
        })

        {
          inherit (value)
            primary
            realName
            enable
            ;
          address = name;

          mbsync.enable = true;
          mbsync.create = "both"; # Allow mbsync to create necessary local directories.
          mbsync.expunge = "both";
          mu.enable = true;
          msmtp.enable = true;
        }
      ]
    ) enabledEmailAccounts;

    # Use enabledEmailAccountsList so that the first context is the primary account.
    home.file.".emacs.d/user-lisp/init-mu4e-contexts.el".text = ''
      ;;; -*- lexical-binding: t; -*-

      (defvar mu4e-contexts)
      (declare-function make-mu4e-context "mu4e-context")

      (setq mu4e-contexts (list ${
        lib.strings.concatStrings (lib.lists.map (value: mkMu4eContext value) enabledEmailAccountsList)
      }))

      (provide 'init-mu4e-contexts)
    '';
  };
}
