{ pkgs, lib, ... }:
let
  inject-jyutping = "6fbd51fa-0351-444c-ad29-4347c038650f";
  _1password = "d634138d-c276-4fc8-924b-40a0ea21d284";
  stylus = "7a7a4a92-a2a0-41d1-9fd7-1e92480d612d";
  violentmonkey = "aecec67f-0d10-4fa7-b7c7-609a2db280cf";
  libstylus = import ./libstylus.nix { inherit lib; };
  libviolentmonkey = import ./libviolentmonkey.nix { inherit pkgs lib; };

  listdir = path: builtins.map (s: path + ("/" + s)) (builtins.attrNames (builtins.readDir path));
in
{
  # The documentation of programs.firefox.package explains how to use an
  # unwrapped Firefox, which we need because only an unwrapped Firefox.app keeps Mozilla's signature.
  # See https://nix-community.github.io/home-manager/options/home-manager/programs/firefox.html#opt-programs.firefox.package
  #
  # Here are the steps we need to take.
  # 1. Set programs.firefox.package to null, so that home-manager only manages the profile.
  #    pkgs.firefox and pkgs.firefox-bin are wrapped by wrapFirefox,
  #    which replaces Contents/MacOS/firefox with a shell script,
  #    so the bundle is no longer Mozilla-signed.
  #    The 1Password browser extension expects a Mozilla-signed Firefox.app.
  #    See https://support.1password.com/additional-browsers/?mac
  # 2. To install Firefox, add pkgs.firefox-bin-unwrapped to home.packages.
  #    With targets.darwin.copyApps.enable being true (the default when stateVersion >= 25.11),
  #    this will install a copy of Mozilla-signed Firefox.app.
  #    See https://nix-community.github.io/home-manager/options/home-manager/targets.html#opt-targets.darwin.copyApps.enable
  # 3. According to the documentation of programs.firefox.package, we need to
  #    make sure when Firefox.app launches, it sees the environment variable
  #    MOZ_LEGACY_PROFILES=1
  #    Otherwise, Firefox will attempt to write `profiles.ini`,
  #    which is a symlink to the Nix store.
  #    We do this by defining a launchd agent to run
  #    /bin/launchctl setenv MOZ_LEGACY_PROFILES 1
  # 4. Set programs.firefox.policies.DisableAppUpdate to true.
  #    The copy of Firefox.app made by copyApps is writable, so Firefox can update
  #    itself.
  #    Nothing else disables updates for us:
  #    pkgs.firefox-bin-unwrapped adds a policies.json with DisableAppUpdate only on
  #    Linux,
  #    and wrapFirefox disables updates by adding Contents/Resources/is-packaged-app,
  #    which would break the signature.
  #    With programs.firefox.package being null, home-manager writes the policies
  #    to the macOS user defaults domain org.mozilla.firefox, which Firefox reads,
  #    so the app bundle is left untouched.
  #    If Firefox did update itself, the next home-manager switch would replace the
  #    app bundle with the older version in the Nix store.
  #    Firefox refuses by default to open a profile last used by a newer version,
  #    and offers to create a new profile instead.
  programs.firefox.package = null;
  launchd.agents.firefox-legacy-profiles = {
    enable = true;

    # When waitForNixStore is true,
    # the agent is shown as "sh" in Login Items & Extensions in Settings.
    waitForNixStore = true;
    config.RunAtLoad = true;

    config.ProgramArguments = [
      "/bin/launchctl"
      "setenv"
      "MOZ_LEGACY_PROFILES"
      "1"
    ];
  };
  home.packages = with pkgs; [
    firefox-bin-unwrapped
  ];
  programs.firefox.policies.DisableAppUpdate = true;

  programs.firefox.enable = true;
  # On Darwin with home.stateVersion >= 26.11, the default value of programs.firefox.configPath
  # depends on whether programs.firefox.package is null or not.
  # We set it unconditionally to the conventional value that a stock Mozilla-signed Firefox.app expects.
  # This will avoid surprise if we later on change programs.firefox.package to non-null.
  # See https://github.com/nix-community/home-manager/blob/release-26.11/modules/programs/firefox/default.nix#L102
  programs.firefox.configPath = "Library/Application Support/Firefox";

  programs.firefox.profiles.default.extensions.packages = [
    pkgs.nur.repos.rycee.firefox-addons.onepassword-password-manager
    pkgs.nur.repos.rycee.firefox-addons.web-clipper-obsidian
    pkgs.nur.repos.rycee.firefox-addons.violentmonkey
    pkgs.nur.repos.rycee.firefox-addons.stylus
    pkgs.nur.repos.rycee.firefox-addons.brandon1024-find # Hit CTRL+SHIFT+F to open the search box
    pkgs.nur.repos.natsukium.my-firefox-addons.adguard-adblocker
    pkgs.firefox-addon-inject-jyutping
  ];

  # How does this work?
  # When we specify any settings of any extensions,
  # home-manager set extensions.webextensions.ExtensionStorageIDB.enabled to false.
  # https://github.com/nix-community/home-manager/blob/release-25.05/modules/programs/firefox/mkFirefoxModule.nix#L91
  #
  # This turns off IndexedDB storage of extension,
  # instead extension storage is now <profile>/browser-extension-data/<extension-id>/storage.js
  # storage.js is just a JSON file.
  # These JSON files are captured by tweaking the extension with GUI,
  # stripping any sensitive information.
  #
  # programs.firefox.profiles.default.extensions.force is a flag that
  # home-manager asks us to set to true to acknowledge that
  # every time home-manager switch is taken, the storage.js will be overwritten.
  programs.firefox.profiles.default.extensions.force = true;
  programs.firefox.profiles.default.extensions.settings."adguardadblocker@adguard.com".settings =
    builtins.fromJSON (builtins.readFile ./adguard.json);
  programs.firefox.profiles.default.extensions.settings."{${stylus}}".settings =
    libstylus.mkSettings (listdir ./stylus);
  programs.firefox.profiles.default.extensions.settings."{${violentmonkey}}".settings =
    libviolentmonkey.mkSettings (listdir ./violentmonkey);

  programs.firefox.profiles.default.settings = {
    # Automatically enable installed add-ons.
    "extensions.autoDisableScopes" = 0;

    # Hide the warning in about:config
    "browser.aboutConfig.showWarning" = false;

    # Restore previous session.
    "browser.startup.page" = 3;
    # Do not warn on quit with keyboard shortcut.
    "browser.warnOnQuitShortcut" = false;

    # Show a blank page for new tab.
    "browser.newtabpage.enabled" = false;

    # Show a blank page for home.
    "browser.startup.homepage" = "chrome://browser/content/blanktab.html";

    # HTTPS only.
    "dom.security.https_only_mode" = true;

    # Enable Vertical tabs.
    "sidebar.verticalTabs" = true;

    # Hide bookmark toolbar.
    "browser.toolbars.bookmarks.visibility" = "never";

    # Never translate the languages I speak.
    "browser.translations.neverTranslateLanguages" = "en,ja,zh-Hans,zh-Hant";

    # Customize the UI.
    "browser.uiCustomization.state" = {
      placements = {
        "widget-overflow-fixed-list" = [ ];
        "unified-extensions-area" = [ ];
        "nav-bar" = [
          "back-button"
          "forward-button"
          "vertical-spacer"
          "urlbar-container"
          "downloads-button"
          "_${inject-jyutping}_-browser-action"
          "_${_1password}_-browser-action"
          "adguardadblocker_adguard_com-browser-action"
          "clipper_obsidian_md-browser-action"
          "_${violentmonkey}_-browser-action"
          "_${stylus}_-browser-action"
          "unified-extensions-button"
        ];
        TabsToolbar = [ ];
        "vertical-tabs" = [
          "tabbrowser-tabs"
        ];
        PersonalToolbar = [
          "import-button"
          "personal-bookmarks"
        ];
      };
      seen = [
        "developer-button"
        "screenshot-button"
        "adguardadblocker_adguard_com-browser-action"
        "clipper_obsidian_md-browser-action"
        "_${inject-jyutping}_-browser-action"
        "_${_1password}_-browser-action"
        "_${violentmonkey}_-browser-action"
        "_${stylus}_-browser-action"
      ];
      dirtyAreaCache = [
        "nav-bar"
        "vertical-tabs"
        "PersonalToolbar"
        "TabsToolbar"
        "unified-extensions-area"
      ];
      currentVersion = 23;
      newElementCount = 6;
    };
  };
}
