{ pkgs, config, ... }:
{
  imports = [
    ./x-davmail.nix
    ./x-pizauth.nix
    ./x-mu4e.nix
    ./x-notmuch.nix
    ./x-password.nix
  ];

  config = {
    # This program synchronizes emails via IMAP.
    # The configuration of this program is at ~/.config/isyncrc
    programs.mbsync.enable = true;
    # mu4e moves a message (trash, refile) by renaming it into another folder.
    # mbsync sees the renamed file as a new message and uploads it.
    #
    # When CopyArrivalDate is no (the default), the uploaded copy gets the upload time
    # as its internal date (an IMAP term) on the server.
    # The implication is that if the mail client sorts messages by internal date,
    # the uploaded copy would appear as newly arrived.
    #
    # When CopyArrivalDate is yes, mbsync sets the mtime of the file
    # to the internal date when it saves the mail locally.
    # When mbsync uploads the file, it reads the mtime and sends it back.
    programs.mbsync.extraConfig = ''
      CopyArrivalDate yes


    '';
    nixpkgs.overlays = [
      (final: prev: {
        # XOAUTH2 is not enabled by default.
        isync = prev.isync.override {
          withCyrusSaslXoauth2 = true;
        };
      })
    ];

    programs.lieer.enable = true;
    programs.notmuch.enable = true;
    # This configuration file is at ~/.config/notmuch/default/config.
    programs.notmuch.settings = {
      # Store the database at ~/Maildir/.notmuch.
      database.path = config.accounts.email.maildirBasePath;
      # Index the email in ~/Maildir/.
      database.mail_root = config.accounts.email.maildirBasePath;
      # With lieer, we do not need to tag anything.
      new.tags = [ ];
    };
    # In notmuch-show-mode, . v uses mailcap to open HTML.
    home.file.".mailcap".text =
      if pkgs.stdenv.isDarwin then
        ''
          text/html; open %s
        ''
      else
        ''
          text/html; xdg-open %s
        '';

    # This program sends emails via SMTP.
    # In particular, it also provides the executable `sendmail` which Emacs can use.
    # The configuration of this program is at ~/.config/msmtp/config
    programs.msmtp.enable = true;

    accounts.email.accounts."louischan0325@gmail.com" = { name, ... }: {
      address = name;

      primary = true;
      flavor = "gmail.com";
      realName = "Louis Chan";
      folders.sent = "[Gmail]/Sent Mail";
      folders.drafts = "[Gmail]/Drafts";
      folders.trash = "[Gmail]/Trash";

      notmuch.enable = true;
      lieer.enable = true;

      # Switched to notmuch with lieer;
      # mu with mbsync configuration kept for reference.
      #
      # mbsync.enable = true;
      # # Allow mbsync to create necessary local directories.
      # mbsync.create = "maildir";
      # # Keep Expunge None to avoid any accident.
      # mbsync.expunge = "none";
      # mbsync.extraConfig.account = {
      #   AuthMechs = "XOAUTH2";
      # };
      # mu.enable = true;
      # x-mu4e.enable = true;
      # x-mu4e.context.name = "gmail";
      # x-mu4e.context.mu4e-sent-messages-behavior = "delete";
      # x-mu4e.context.maildirs.archive.folder = "[Gmail]/All Mail";
      # x-mu4e.context.maildirs.junk.folder = "[Gmail]/Spam";

      x-pizauth.enable = true;
      x-pizauth.sopsClientID = "pizauth/google/client_id";
      x-pizauth.sopsClientSecret = "pizauth/google/client_secret";
      msmtp.enable = true;
      msmtp.extraConfig = {
        auth = "xoauth2";
      };
    };

    accounts.email.accounts."chankawai49@netvigator.com" = { name, ... }: {
      address = name;

      flavor = "plain";
      userName = name;
      realName = "Louis Chan";

      x-password.enable = true;
      x-password.sopsPassword = "chankawai49_at_netvigator_dot_com/password";

      x-mu4e.enable = true;
      x-mu4e.context.name = "netvigator";

      imap.host = "imap.netvigator.com";
      imap.port = 993;
      imap.tls.enable = true;
      smtp.host = "smtp.netvigator.com";
      smtp.port = 465;
      smtp.tls.enable = true;

      mbsync.enable = true;
      # Allow mbsync to create necessary local directories.
      mbsync.create = "maildir";
      # Keep Expunge None to avoid any accident.
      mbsync.expunge = "none";

      mu.enable = true;

      msmtp.enable = true;
    };

    accounts.email.accounts."louischan0325@hotmail.com" = { name, ... }: {
      # As of davmail 6.8.0, it does not run an HTTP server to handle the OAuth redirect URI.
      # Instead, it expects us to copy the redirect URI and paste it to the terminal.
      # Therefore, the value of the redirect URI really does not matter, as long as it is an allowed redirect URI.
      #
      # Here are the steps to create an OAuth2 application.
      # 1. Visit https://portal.azure.com
      # 2. Go to "Microsoft Entra ID"
      # 3. Go to "App registrations"
      # 4. Create a client with a redirect URI of native client. A native client does not (and cannot) use client secret.
      #    Use "http://localhost/" as the redirect URI, as mentioned above, no server is expected to be running at 127.0.0.1:80
      # 5. Go to "Manage -> Authentication"
      #   5.1. Go to "Settings". Make sure "Allow public client flows" is enabled.
      #   5.2. Go to "Supported Accounts". Make sure it is "Any Entra ID Tenant + Personal Microsoft accounts".
      #   5.3. Go to "Redirect URI configuration". Make sure there is a "Mobile and desktop applications" with redirect URI "http://localhost/".
      # 6. Go to "Manage -> API permissions"
      #   6.1. Add the scope davmail uses by default. As of davmail 6.8.0, they are:
      #        - Under "Microsoft Graph -> Delegated Permissions -> OpenId permissions"
      #          - `offline_access`
      #          - `openid`
      #          - `profile`
      #        - Under "Microsoft Graph -> Delegated Permissions -> Mail"
      #          - `Mail.ReadWrite`
      #          - `Mail.ReadWrite.Shared`
      #          - `Mail.Send`
      #        - Under "Microsoft Graph -> Delegated Permissions -> MailboxSettings"
      #          - `MailboxSettings.Read`
      #        - Under "Microsoft Graph -> Delegated Permissions -> Calendars"
      #          - `Calendars.ReadWrite`
      #        - Under "Microsoft Graph -> Delegated Permissions -> Contacts"
      #          - `Contacts.ReadWrite`
      #        - Under "Microsoft Graph -> Delegated Permissions -> Tasks"
      #          - `Tasks.ReadWrite`
      #
      # When we run davmail in headless mode, it can print the authorization URL when we run `mbsync EMAIL`.
      # It does not print the authorization URL on second attempt, so we have to restart the server if we want to retry.
      #
      # When it prints the authorization URL, it asks us to paste back the redirect URI.
      # The instruction is incorrect, it is expecting us to paste the URL decoded authorization code.
      # It is very likely that the redirect URI is URL encoded in our browser.
      # What we have to do is to copy the redirect URI to our editor,
      # manually extract the query parameter `code`, and URL decode it.
      #
      # The refresh token is stored by davmail if `davmail.oauth.persistToken=true`.
      # The refresh token is encrypted using the IMAP password as the encryption key.
      # The stored file looks like the following
      #
      # #Oauth tokens
      # #Thu Jul 09 19:01:54 HKT 2026
      # user@example.com={AES}blahblahblah
      #
      # See https://github.com/mguessan/davmail/blob/6.8.0/src/java/davmail/exchange/auth/O365Token.java#L321
      # See https://github.com/mguessan/davmail/blob/6.8.0/src/java/davmail/util/StringEncryptor.java#L40
      # See https://github.com/mguessan/davmail/blob/6.8.0/src/java/davmail/Settings.java#L647
      address = name;
      flavor = "plain";
      userName = name;
      realName = "Louis Chan";

      x-mu4e.enable = true;
      x-mu4e.context.name = "hotmail";
      x-mu4e.context.maildirs.extraMaildirs = [
        {
          folder = "Conversation History";
          shortcutKey = "h";
        }
      ];

      # The host has to be 127.0.0.1, not localhost.
      # Otherwise, mbsync will try to connect via ::1, which davmail does not listen on.
      imap.host = "127.0.0.1";
      imap.port = 1143;
      imap.tls.enable = false;

      smtp.host = "127.0.0.1";
      smtp.port = 1025;
      smtp.tls.enable = false;

      x-davmail.enable = true;
      x-davmail.sopsClientID = "louischan0325_at_hotmail_dot_com/client_id";
      x-davmail.loginURL = "https://login.microsoftonline.com";
      x-davmail.redirectURI = "http://localhost/";
      x-davmail.tenant = "common";
      x-davmail.caldavPort = 1080;
      x-davmail.ldapPort = 1389;
      x-davmail.popPort = 1110;

      mbsync.enable = true;
      # Allow mbsync to create necessary local directories.
      mbsync.create = "maildir";
      # Keep Expunge None to avoid any accident.
      mbsync.expunge = "none";
      mbsync.extraConfig.account = {
        # mbsync requires explictitly enabled LOGIN because TLS is not used.
        AuthMechs = "LOGIN";
      };

      mu.enable = true;

      msmtp.enable = true;
    };
  };
}
