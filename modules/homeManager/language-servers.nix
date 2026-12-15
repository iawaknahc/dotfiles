{ pkgs, ... }:
{
  home.packages = with pkgs; [
    tailwindcss-language-server # Tailwind
    taplo # TOML
    # It provides the following executables:
    # - vscode-css-language-server
    # - vscode-eslint-language-server
    # - vscode-html-language-server
    # - vscode-json-language-server
    vscode-langservers-extracted
  ];
}
