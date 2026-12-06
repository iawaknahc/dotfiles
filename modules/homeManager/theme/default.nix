{
  lib,
  pkgs,
  ...
}:
{
  home.packages = with pkgs; [ tinty ];
  xdg.configFile."tinted-theming/tinty/config.toml".source = ./tinted-theming/tinty/config.toml;

  # JankyBorders
  services.jankyborders.settings = lib.importTOML ./tinted-theming/items/themes/jankyborders-tinted8-catppuccin-mocha.toml;

  # Ghostty
  xdg.configFile."ghostty/themes/ghostty-tinted8-catppuccin-mocha".source =
    ./tinted-theming/items/themes/ghostty-tinted8-catppuccin-mocha;
  programs.ghostty.settings.theme = "ghostty-tinted8-catppuccin-mocha";

  # Fish
  xdg.configFile."fish/themes/fish-tinted8-catppuccin-mocha.theme".source =
    ./tinted-theming/items/themes/fish-tinted8-catppuccin-mocha.theme;
  programs.fish.shellInit = ''
    fish_config theme choose fish-tinted8-catppuccin-mocha
  '';

  # Btop
  programs.btop.themes.btop-tinted8-catppuccin-mocha = ./tinted-theming/items/themes/btop-tinted8-catppuccin-mocha.theme;
  programs.btop.settings.color_theme = "btop-tinted8-catppuccin-mocha.theme";

  # Atuin
  programs.atuin.themes.atuin-tinted8-catppuccin-mocha = ./tinted-theming/items/themes/atuin-tinted8-catppuccin-mocha.toml;
  programs.atuin.settings.theme.name = "atuin-tinted8-catppuccin-mocha";
}
