{ inputs, pkgs, ... }:
{
  imports = [ inputs.catppuccin.homeModules.catppuccin ];
  config = {
    # vivid set LS_COLORS
    # https://github.com/sharkdp/vivid
    programs.vivid.enable = true;
    programs.vivid.enableBashIntegration = true;
    programs.vivid.enableFishIntegration = true;
    programs.vivid.enableZshIntegration = true;
    programs.vivid.enableNushellIntegration = true;

    mypython.packages = [
      (python-pkgs: [ python-pkgs.catppuccin ])
    ];

    home.packages = with pkgs; [
      catppuccin-whiskers
    ];
    catppuccin.flavor = "mocha";
    catppuccin.accent = "blue";
    # Do not enable all supported programs.
    # Instead, we explicitly enable the programs we want.
    catppuccin.autoEnable = false;
    catppuccin.enable = true;

    catppuccin.atuin.enable = false;
    catppuccin.alacritty.enable = false;
    catppuccin.btop.enable = false;
    catppuccin.fish.enable = false;
    catppuccin.fzf.enable = true;
    catppuccin.ghostty.enable = false;
    catppuccin.kitty.enable = false;
    catppuccin.mpv.enable = true;
    catppuccin.nushell.enable = true;
    catppuccin.starship.enable = true;
    catppuccin.tmux.enable = false;
    catppuccin.vivid.enable = true;

    services.jankyborders.settings = {
      active_color = "0xff89b4fa";
      inactive_color = "0xff1e1e2e";
    };

    # wezterm has catppuccin bundled so we need not enable it here.
  };
}
