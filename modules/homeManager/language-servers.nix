{ pkgs, ... }:
{
  home.packages = with pkgs; [
    tailwindcss-language-server # Tailwind
    # taplo is no longer maintained.
    # See https://github.com/tamasfe/taplo/issues/715
    tombi
    # It provides the following executables:
    # - vscode-css-language-server
    # - vscode-eslint-language-server
    # - vscode-html-language-server
    # - vscode-json-language-server
    vscode-langservers-extracted
    # A language server for Markdown.
    rumdl
  ];
}
