_: {
  config = {
    # Since stateVersion 25.11, home-manager can now
    # copy macOS apps and make them Spotlight friendly.
    # See https://nix-community.github.io/home-manager/options.xhtml#opt-targets.darwin.copyApps.enable
    # You will likely encounter weird error in the switch that involves stateVersion change.
    # In that case, you delete $HOME/Applications/Home Manager*
    home.stateVersion = "26.11";
    programs.home-manager.enable = true;

    # The App Management check runs `tccutil reset SystemPolicyAppBundles` without a bundle ID
    # when the app running the switch lacks the permission,
    # which revokes App Management from every app, not only that one.
    # See https://github.com/nix-community/home-manager/blob/release-26.11/modules/targets/darwin/copyapps.nix
    #
    # Setting this to false can prevent the following from happening:
    # 1. Assume targets.darwin.copyApps.enableChecks is true.
    # 2. Run `nh home switch .` in Ghostel (Emacs), observe a failure due to missing App Management permission.
    # 3. Grant the permission to Emacs and re-run. Emacs can now run `nh home switch .` without a problem.
    # 4. Run `nh home switch .` in Ghostty, which does not have the permission yet, observe a failure.
    # 5. The check revokes the App Management permissions of all apps, including Emacs.
    # 6. Grant the permission to Ghostty and re-run. Ghostty can now run `nh home switch .` without a problem.
    # 7. We are back to Step 2.
    #
    # Without the check, a switch from an app without the permission fails with "Operation not permitted",
    # and the permission has to be granted in System Settings > Privacy & Security > App Management.
    targets.darwin.copyApps.enableChecks = false;

    # It may be tempting to set XDG_*_HOME, in order to "correct"
    # the behavior of some CLI programs written in Rust, using the library
    # https://github.com/dirs-dev/directories-rs
    # That library does not follow XDG convention when the platform is macOS.
    # See https://github.com/dirs-dev/directories-rs/issues/47#issuecomment-2278253036
    # It seems that if the CLI program has switched to
    # https://github.com/lunacookies/etcetera
    # and use XDG convention, it would behave in a way most people expect.
    # However, when the shell is launched by a terminal, XDG_*_HOME is not set yet.
    #
    # Since 26.05, some modules in home-manager respect xdg.enable.
    # In particular, nushell and zsh respect it.
    xdg.enable = true;
  };
  imports = [
    ./nix.nix
    ./nixPath.nix
    ./nixd.nix
    ./nix-index-database.nix

    ./android-nixpkgs.nix

    ./currency.nix

    ./git-sync.nix

    ./input-method.nix
    ./rime

    ./fonts.nix
    ./theme

    ./unicode

    ./tiling-window-manager

    ./karabiner.nix

    # For showing a customized date pattern in the menu bar on macOS.
    ./itsycal.nix

    ./hammerspoon

    ./x-alfred.nix
    ./alfred

    # Terminals.
    ./terminal.nix
    ./tmux
    ./kitty
    ./alacritty.nix
    ./wezterm.nix
    ./ghostty.nix

    # Browsers
    ./firefox

    # Shells.
    ./shell-integration.nix
    ./environment-variables.nix
    ./bash.nix
    ./x-elvish.nix
    ./elvish.nix
    ./fish
    ./nushell
    ./zsh.nix
    ./starship
    ./shell-completion.nix
    ./direnv.nix
    ./atuin.nix
    ./zoxide.nix
    ./ls.nix

    # Collections of programs.
    ./replace-macos-stock-programs.nix
    ./my-scripts
    ./simple-programs.nix
    ./language-servers.nix
    ./archive-and-compression.nix
    ./diff-and-patch.nix
    ./grep-and-sed.nix
    ./pager.nix
    ./networking-tools.nix
    ./browser-automation.nix
    ./multimedia.nix
    ./grammar-and-spell-checking
    ./yaml.nix

    ./awk.nix
    ./clojure.nix
    ./dart.nix
    ./go.nix
    ./hy.nix
    ./janet.nix
    ./java.nix
    ./javascript.nix
    ./lua.nix
    ./perl.nix
    ./x-python.nix
    ./python.nix
    ./ruby.nix
    ./rust.nix
    ./zig.nix

    # Text editors.
    ./vim
    ./neovim
    ./emacs

    # Individual programs that require configurations.
    ./_1password.nix
    ./man.nix
    ./mkcert.nix
    ./git.nix
    ./fd.nix
    ./fzf.nix
    ./ripgrep.nix
    ./tldr
    ./gcloud.nix
    ./gnuinfo
    ./btop.nix
    ./fastfetch.nix
    ./tailscale.nix
    ./timg.nix
    ./jq.nix
    ./obsidian.nix
    ./jupyter.nix
    ./pdf.nix
    ./yt-dlp.nix
    ./texlive.nix

    # Plaintext accounting
    ./beancount

    ./claude
    ./coding-agent
    #./llama-cpp
    #./pi-coding-agent

    # PGP and friends
    ./pgp.nix
    ./ssh.nix
    ./sops-nix.nix
    ./age.nix

    # Email
    ./email

    ./contact

    ./ascii

    ./emulators.nix

    ./macos_os_log.nix

    # Flutter is now installed per project with flake.nix
  ];
}
