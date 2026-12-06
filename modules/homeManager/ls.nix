{ pkgs, ... }:
{
  # Use GNU coreutils ls.
  # Emacs ls-lisp emulates GNU coreutils ls.
  home.shellAliases = {
    ls = "${pkgs.coreutils-prefixed}/bin/gls --classify=auto --color=auto --hyperlink=auto --human-readable --group-directories-first";
  };

  # eza is a tool bundled in Omarchy
  # https://learn.omacom.io/2/the-omarchy-manual/57/shell-tools#eza
  programs.eza.enable = false;
  programs.eza.enableBashIntegration = false;
  programs.eza.enableFishIntegration = false;
  programs.eza.enableZshIntegration = false;
  programs.eza.enableNushellIntegration = false; # We are not going to override `ls` in Nushell.
  # What eza is missing is order of columns.
  # The order of the original `ls -l` is
  # - permission
  # - links
  # - user
  # - group
  # - size
  # - mtime
  # - name
  # See https://github.com/eza-community/eza/issues/148
  programs.eza.extraOptions = [
    # Though the manpage says automatic is a valid value, it is not.
    "--classify=auto"

    # These two flags make the output match closer to `ls -l`
    "--links"
    "--group"

    "--git"
  ];

  # Just configure lsd as a comparison to eza.
  # The shell integrations are not enabled.
  programs.lsd.enable = false;
  programs.lsd.settings = {
    icons = {
      when = "never";
    };
    indicators = true;
    blocks = [
      "permission"
      "links"
      "user"
      "group"
      "size"
      "date"
      "git"
      "name"
    ];
  };
}
