{
  pkgs,
  config,
  lib,
  ...
}:
let
  davmailAccounts = lib.lists.filter (a: a.enable && a.x-davmail.enable) (
    lib.attrsets.attrValues config.accounts.email.accounts
  );
  davmailEnable = (builtins.length davmailAccounts) > 0;
  mkDavMailLaunchdAgentName =
    address: "${builtins.replaceStrings [ "@" "." "+" ] [ "_at_" "_dot_" "_plus_" ] address}_davmail";
in
{
  options = {
    accounts.email.accounts = lib.mkOption {
      type = lib.types.attrsOf (
        lib.types.submodule (
          { config, ... }:
          {
            options.x-davmail = {
              enable = lib.mkEnableOption "x-davmail";
              sopsClientID = lib.mkOption {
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
              ldapPort = lib.mkOption {
                type = lib.types.int;
              };
              popPort = lib.mkOption {
                type = lib.types.int;
              };
            };
            config = lib.mkIf config.x-davmail.enable {
              # The password command is expected to print something, otherwise, mbsync will skip the account.
              passwordCommand = "printf unimportant";
            };
          }
        )
      );
    };
  };
  config = lib.mkIf davmailEnable {
    home.packages = with pkgs; [
      davmail
    ];

    sops.secrets = lib.attrsets.listToAttrs (
      lib.lists.map (account: {
        name = account.x-davmail.sopsClientID;
        value = { };
      }) davmailAccounts
    );

    sops.templates = lib.attrsets.listToAttrs (
      lib.lists.map (account: {
        name = "${account.name}/davmail.properties";
        value = {
          mode = "0600";
          path = "${config.xdg.configHome}/davmail/${account.name}/davmail.properties";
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
            davmail.loginUrl=${account.x-davmail.loginURL}
            davmail.enableGraph=true
            davmail.enableOidc=true
            davmail.oauth.persistToken=true
            davmail.oauth.tokenFilePath=${config.xdg.stateHome}/davmail/${account.name}/oauth-tokens.properties
            davmail.oauth.clientId=${config.sops.placeholder."${account.x-davmail.sopsClientID}"}
            davmail.oauth.redirectUri=${account.x-davmail.redirectURI}
            davmail.oauth.tenantId=${account.x-davmail.tenant}

            davmail.caldavPort=${toString account.x-davmail.caldavPort}
            davmail.imapPort=${toString account.imap.port}
            davmail.ldapPort=${toString account.x-davmail.ldapPort}
            davmail.popPort=${toString account.x-davmail.popPort}
            davmail.smtpPort=${toString account.smtp.port}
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
      }) davmailAccounts
    );

    launchd.agents = lib.attrsets.listToAttrs (
      lib.lists.map (account: {
        name = "${mkDavMailLaunchdAgentName account.name}";
        value = {
          enable = true;

          # When waitForNixStore is true,
          # the agent is shown as "sh" in Login Items & Extensions in Settings.
          waitForNixStore = true;
          config.RunAtLoad = true;
          config.KeepAlive = true;

          config.ProgramArguments = [
            "${pkgs.macos_os_log}/bin/macos_os_log"
            "davmail"
            "${pkgs.davmail}/bin/davmail"
            # Ensure DavMail always run in server mode even the configuration file
            # cannot be loaded.
            "-server"
            "${config.xdg.configHome}/davmail/${account.name}/davmail.properties"
          ];
        };
      }) davmailAccounts
    );
  };
}
