{ config, pkgs, ... }:
{
  programs.ghostty.enable = true;
  programs.ghostty.package = pkgs.ghostty-bin;
  programs.ghostty.installBatSyntax = false;
  programs.ghostty.installVimSyntax = false;
  # shell-integration = "detect" does not work because
  # nix-darwin overwrites `XDG_DATA_DIRS` set by Ghostty before fish can read it.
  programs.ghostty.enableBashIntegration = true;
  programs.ghostty.enableFishIntegration = true;
  # FIXME: Enable programs.ghostty.enableNushellIntegration
  # This feature was landed 2026-12-07.
  # See https://github.com/nix-community/home-manager/pull/8367
  # programs.ghostty.enableNushellIntegration = true;
  programs.ghostty.enableZshIntegration = true;

  # Install the terminfo to ~/.terminfo so that Emacs.app can read it.
  # This is necessary if we want to run `emacsclient -t` in Ghostty.
  home.file.".terminfo/78/xterm-ghostty".source =
    "${config.programs.ghostty.package.terminfo}/share/terminfo/78/xterm-ghostty";

  # Ghostty sets MANPATH.
  # See https://github.com/ghostty-org/ghostty/blob/v1.3.1/src/termio/Exec.zig#L722
  # But the explicit setting of MANPATH is problematic.
  # See https://github.com/ghostty-org/ghostty/discussions/4532
  # So we unset MANPATH here.
  programs.bash.bashrcExtra = ''
    if [ -n "$MANPATH" ]; then
      unset MANPATH
    fi
  '';
  programs.x-elvish.rcExtra = ''
    if (has-env MANPATH) {
      del E:MANPATH
    }
  '';
  programs.fish.shellInit = ''
    if set -q
      set --erase MANPATH
    end
  '';
  programs.zsh.initContent = ''
    if [ -n "$MANPATH" ]; then
      unset MANPATH
    fi
  '';
  programs.nushell.extraConfig = ''
    if 'MANPATH' in $env {
      hide-env MANPATH
    }
  '';

  programs.ghostty.settings = {
    # Disable the confirm closing dialog, so that it never block macOS update restart.
    confirm-close-surface = false;

    # Treat the left option key as ALT, keeping the right option key unchanged.
    # In Karabiner, I have configured the right option key to type more symbols.
    # So it follows logically that the left option key should be remapped to something more useful.
    macos-option-as-alt = "left";

    font-family = [
      "" # Reset instead of appending to the default.
      "JetBrains Mono NL"
      "JuliaMono"
      "Symbols Nerd Font Mono"
    ];
    # Use font-font-codepoint-map to force Ghostty to use Nerd Font
    font-codepoint-map = [
      "U+E000-U+F8FF=Symbols Nerd Font Mono"
      "U+F0000-U+FFFFD=Symbols Nerd Font Mono"
    ];
    font-style = "Light";
    font-style-bold = "Bold";
    font-style-italic = "Light Italic";
    font-style-bold-italic = "Bold Italic";
    font-size = 13;

    command = "${config.home.profileDirectory}/bin/fish --login --interactive";
    # We have to use `exec nu` because Nushell is not supported by nix-darwin.
    # We need a supported shell to be initialized first (e.g. setting PATH).
    # And then we use `exec nu` to switch to Nushell WITHOUT adding SHLVL.
    #command = "${config.home.profileDirectory}/bin/bash -c 'exec nu --login --interactive'";

    # We keep cursor-style unset.
    # The default is block, which also matches the default of Emacs.
    # cursor-style = "block";
    cursor-style-blink = false;
    # It is better not to set cursor-color and cursor-text.
    #
    # We want to be able to locate the cursor very easily.
    # Thus, the cursor should always have the same color.
    # If we set it to "cell-background", it will be indistinguishable from the cell background.
    # If we set it to "cell-foreground", it will not always be the same easy-to-locate color.

    shell-integration = "detect";
    shell-integration-features = "cursor,no-sudo,title,ssh-env,ssh-terminfo,no-path";

    macos-titlebar-style = "transparent"; # "transparent" is the default value.
    window-padding-balance = true; # window-padding-color has no visual effects if window-padding-balance is false.
    # On 2026-06-18, I tried configuring window-padding-color but it does not do what I expect.
    #
    # It does not extend to the macOS title bar.
    # The color of the macOS title bar is still the background color of Ghostty.
    #
    # It also does not work well if the tmux status contains rounded elements.
    # window-padding-color = "extend-always";
  };
}
