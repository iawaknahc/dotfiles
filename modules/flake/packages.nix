{ withSystem, ... }: # This scope is in `flake` module.
let
  UAX44-ucd = { callPackage }: callPackage ../../packages/UAX44-ucd.nix { };
  UTS39-security = { callPackage }: callPackage ../../packages/UTS39-security.nix { };
  UTS46-idna = { callPackage }: callPackage ../../packages/UTS46-idna.nix { };
  UTS51-emoji = { callPackage }: callPackage ../../packages/UTS51-emoji.nix { };
  UTS58-linkification = { callPackage }: callPackage ../../packages/UTS58-linkification.nix { };
  ucdxml-ucd-nounihan-flat =
    { callPackage }: callPackage ../../packages/ucdxml-ucd-nounihan-flat.nix { };

  cldr-json = { callPackage }: callPackage ../../packages/cldr-json.nix { };

  nu_plugin_dt = { callPackage }: callPackage ../../packages/nu_plugin_dt.nix { };
  nu_plugin_regex = { callPackage }: callPackage ../../packages/nu_plugin_regex.nix { };
  beanfmt = { callPackage }: callPackage ../../packages/beanfmt.nix { };
  beancount-format = { callPackage }: callPackage ../../packages/beancount-format.nix { };
  alfred-workflow-switch-appearance =
    { callPackage }: callPackage ../../packages/alfred-workflow-switch-appearance.nix { };
  EmmyLua_spoon = { callPackage }: callPackage ../../packages/EmmyLua_spoon.nix { };
  tree-sitter-numbat = { callPackage }: callPackage ../../packages/tree-sitter-numbat.nix { };
  nvim-colors = { callPackage }: callPackage ../../packages/nvim-colors.nix { };
  my-ggufs = { callPackage }: callPackage ../../packages/my-ggufs.nix { };

  librime-lua-typedef = { callPackage }: callPackage ../../packages/librime-lua-typedef.nix { };
  librime-predict = { callPackage }: callPackage ../../packages/librime-predict.nix { };
  rime-cangjie = { callPackage }: callPackage ../../packages/rime-cangjie.nix { };
  rime-cantonese = { callPackage }: callPackage ../../packages/rime-cantonese.nix { };
  words-hk-word-frequency-list =
    { callPackage }: callPackage ../../packages/words-hk-word-frequency-list.nix { };
  words-hk-character-frequency-list =
    { callPackage }: callPackage ../../packages/words-hk-character-frequency-list.nix { };
  cangjie5-rime = { callPackage }: callPackage ../../packages/cangjie5-rime.nix { };

  busted-typedef = { callPackage }: callPackage ../../packages/busted-typedef.nix { };
  luassert-typedef = { callPackage }: callPackage ../../packages/luassert-typedef.nix { };

  py2hy = { callPackage }: callPackage ../../packages/py2hy.nix { };
  beancount2ledger = { callPackage }: callPackage ../../packages/beancount2ledger.nix { };
  autobean_refactor = { callPackage }: callPackage ../../packages/autobean_refactor.nix { };
  autobean_format = { callPackage }: callPackage ../../packages/autobean_format.nix { };
  pyxirr = { callPackage }: callPackage ../../packages/pyxirr.nix { };
  rassumfrassum = { callPackage }: callPackage ../../packages/rassumfrassum.nix { };

  emacs-ecard = { callPackage }: callPackage ../../packages/emacs-ecard.nix { };

  gl-mahjongtile-clr = { callPackage }: callPackage ../../packages/gl-mahjongtile-clr.nix { };

  macos_os_log = { callPackage }: callPackage ../../packages/macos_os_log { };

  firefox-addon-inject-jyutping =
    { callPackage, buildFirefoxXpiAddon }:
    callPackage ../../packages/firefox-addon-inject-jyutping.nix { inherit buildFirefoxXpiAddon; };
in
{
  # Add packages to this flake.
  perSystem =
    { pkgs, ... }:
    let
      buildFirefoxXpiAddon = pkgs.nur.repos.rycee.lib.mozilla.mkBuildMozillaXpiAddon {
        inherit (pkgs) fetchurl stdenv;
      };
    in
    {
      packages = {
        UAX44-ucd = UAX44-ucd { callPackage = pkgs.callPackage; };
        UTS39-security = UTS39-security { callPackage = pkgs.callPackage; };
        UTS46-idna = UTS46-idna { callPackage = pkgs.callPackage; };
        UTS51-emoji = UTS51-emoji { callPackage = pkgs.callPackage; };
        UTS58-linkification = UTS58-linkification { callPackage = pkgs.callPackage; };
        ucdxml-ucd-nounihan-flat = ucdxml-ucd-nounihan-flat { callPackage = pkgs.callPackage; };

        cldr-json = cldr-json { callPackage = pkgs.callPackage; };

        nu_plugin_dt = nu_plugin_dt { callPackage = pkgs.callPackage; };
        nu_plugin_regex = nu_plugin_regex { callPackage = pkgs.callPackage; };
        beanfmt = beanfmt { callPackage = pkgs.callPackage; };
        beancount-format = beancount-format { callPackage = pkgs.callPackage; };
        alfred-workflow-switch-appearance = alfred-workflow-switch-appearance {
          callPackage = pkgs.callPackage;
        };
        EmmyLua_spoon = EmmyLua_spoon { callPackage = pkgs.callPackage; };
        tree-sitter-numbat = tree-sitter-numbat { callPackage = pkgs.callPackage; };
        nvim-colors = nvim-colors { callPackage = pkgs.callPackage; };
        my-ggufs = my-ggufs { callPackage = pkgs.callPackage; };

        librime-lua-typedef = librime-lua-typedef { callPackage = pkgs.callPackage; };
        librime-predict = librime-predict { callPackage = pkgs.callPackage; };
        rime-cangjie = rime-cangjie { callPackage = pkgs.callPackage; };
        rime-cantonese = rime-cantonese { callPackage = pkgs.callPackage; };
        words-hk-word-frequency-list = words-hk-word-frequency-list { callPackage = pkgs.callPackage; };
        words-hk-character-frequency-list = words-hk-character-frequency-list {
          callPackage = pkgs.callPackage;
        };
        cangjie5-rime = cangjie5-rime { callPackage = pkgs.callPackage; };

        busted-typedef = busted-typedef { callPackage = pkgs.callPackage; };
        luassert-typedef = luassert-typedef { callPackage = pkgs.callPackage; };

        py2hy = py2hy { callPackage = pkgs.python3Packages.callPackage; };
        beancount2ledger = beancount2ledger { callPackage = pkgs.python3Packages.callPackage; };
        autobean_refactor = autobean_refactor { callPackage = pkgs.python3Packages.callPackage; };
        autobean_format = autobean_format { callPackage = pkgs.python3Packages.callPackage; };
        pyxirr = pyxirr { callPackage = pkgs.python3Packages.callPackage; };
        rassumfrassum = rassumfrassum { callPackage = pkgs.python3Packages.callPackage; };

        emacs-ecard = emacs-ecard { callPackage = pkgs.emacsPackages.callPackage; };

        gl-mahjongtile-clr = gl-mahjongtile-clr { callPackage = pkgs.callPackage; };

        macos_os_log = macos_os_log { callPackage = pkgs.callPackage; };

        firefox-addon-inject-jyutping = firefox-addon-inject-jyutping {
          inherit buildFirefoxXpiAddon;
          callPackage = pkgs.callPackage;
        };
      };
    };

  # Expose the added packages as an overlay named `default`.
  flake.overlays.default =
    let
      packageOverrides = pyfinal: pyprev: {
        py2hy = py2hy { callPackage = pyfinal.callPackage; };
        beancount2ledger = beancount2ledger { callPackage = pyfinal.callPackage; };
        autobean_refactor = autobean_refactor { callPackage = pyfinal.callPackage; };
        autobean_format = autobean_format { callPackage = pyfinal.callPackage; };
        pyxirr = pyxirr { callPackage = pyfinal.callPackage; };
        rassumfrassum = rassumfrassum { callPackage = pyfinal.callPackage; };

        # The docs/ directory of beanquery will be copied to site-packages/
        # which will clash with The docs/ directory of https://github.com/pyca/cryptography/tree/48.0.0/docs
        #
        # I tried postBuild, preInstall, and postInstall.
        # They all did not work.
        # I haven't studied why it was the case.
        # But postPatch worked for me.
        # Maybe if postPatch is specified, the Python package will be built from source.
        beanquery = pyprev.beanquery.overrideAttrs {
          postPatch = ''
            rm -r ./docs
          '';
        };

        # The Yahoo source converts timestamps to dates with meta.gmtoffset,
        # which is the exchange's UTC offset at the time of the request.
        # See https://github.com/chrisberkhout/pricehist/blob/1.4.16/src/pricehist/sources/yahoo.py#L75
        # Historical timestamps may not share the same offset.
        # For example, `pricehist fetch yahoo HKD=X --start 2026-06-09` run on 2026-10-27 outputs 2026-06-08.
        # It is because 2026-06-09 is in Bristish Summer Time (UTC+1), while 2026-10-27 is in Greenwich Mean Time (UTC+0).
        pricehist = pyprev.pricehist.overrideAttrs (prev: {
          patches = (prev.patches or [ ]) ++ [ ../../packages/pricehist-yahoo-dst.patch ];
        });
      };
    in
    final: prev:
    withSystem prev.stdenv.hostPlatform.system (
      { config, ... }: # `withSystem` brings us to the scope of `perSystem` module. So `config` refers to `perSystem.config`.
      rec {
        UAX44-ucd = config.packages.UAX44-ucd;
        UTS39-security = config.packages.UTS39-security;
        UTS46-idna = config.packages.UTS46-idna;
        UTS51-emoji = config.packages.UTS51-emoji;
        UTS58-linkification = config.packages.UTS58-linkification;
        ucdxml-ucd-nounihan-flat = config.packages.ucdxml-ucd-nounihan-flat;

        cldr-json = config.packages.cldr-json;

        nu_plugin_dt = config.packages.nu_plugin_dt;
        nu_plugin_regex = config.packages.nu_plugin_regex;

        beanfmt = config.packages.beanfmt;
        beancount-format = config.packages.beancount-format;

        alfred-workflow-switch-appearance = config.packages.alfred-workflow-switch-appearance;

        EmmyLua_spoon = config.packages.EmmyLua_spoon;

        tree-sitter-numbat = config.packages.tree-sitter-numbat;

        nvim-colors = config.packages.nvim-colors;

        my-ggufs = config.packages.my-ggufs;

        librime-lua-typedef = config.packages.librime-lua-typedef;
        librime-predict = config.packages.librime-predict;
        rime-cangjie = config.packages.rime-cangjie;
        rime-cantonese = config.packages.rime-cantonese;
        words-hk-word-frequency-list = config.packages.words-hk-word-frequency-list;
        words-hk-character-frequency-list = config.packages.words-hk-character-frequency-list;
        cangjie5-rime = config.packages.cangjie5-rime;
        librime-octagram = (
          prev.librime-octagram.overrideAttrs (prev: {
            # Patch CMakeLists.txt to install the built executable.
            postPatch = (prev.postPatch or "") + ''
              printf 'install(TARGETS build_grammar DESTINATION ''${BIN_INSTALL_DIR})\n' >> ./tools/CMakeLists.txt
            '';
          })
        );
        librime = (
          (prev.librime.override {
            plugins = [
              final.librime-lua
              final.librime-octagram
              final.librime-predict
            ];
          }).overrideAttrs
            (prev: {
              postInstall = (prev.postInstall or "") + ''
                mv $out/bin/build_grammar $out/bin/rime_build_grammar
                mv $out/bin/build_predict $out/bin/rime_build_predict
              '';
            })
        );

        busted-typedef = config.packages.busted-typedef;
        luassert-typedef = config.packages.luassert-typedef;

        hammerspoon-cli = prev.stdenv.mkDerivation {
          name = "hammerspoon-cli";
          pname = "hammerspoon-cli";
          src = builtins.toPath "${final.nur.repos.natsukium.hammerspoon}";
          installPhase = ''
            mkdir -p $out/bin
            mkdir -p $out/share/man/man1
            cp ./Applications/Hammerspoon.app/Contents/Frameworks/hs/hs $out/bin/
            cp ./Applications/Hammerspoon.app/Contents/Resources/man/hs.man $out/share/man/man1/hs.1
          '';
        };

        hammerspoon = prev.symlinkJoin {
          name = final.nur.repos.natsukium.hammerspoon.name;
          paths = [
            hammerspoon-cli
            final.nur.repos.natsukium.hammerspoon
          ];
        };

        python311 = prev.python311.override {
          inherit packageOverrides;
        };

        python312 = prev.python312.override {
          inherit packageOverrides;
        };

        python313 = prev.python313.override {
          inherit packageOverrides;
        };

        python314 = prev.python314.override {
          inherit packageOverrides;
        };

        python315 = prev.python315.override {
          inherit packageOverrides;
        };

        firefox-addon-inject-jyutping = config.packages.firefox-addon-inject-jyutping;

        gl-mahjongtile-clr = config.packages.gl-mahjongtile-clr;

        macos_os_log = config.packages.macos_os_log;
      }
    );
}
