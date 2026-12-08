{
  pkgs,
  ...
}:
{
  # Note that this option DOES NOT install a copy of man.
  # See https://nix-community.github.io/home-manager/release-notes/rl-2605.html#state-version-changes
  #
  # Here is the quote from the release notes
  #   The programs.man.package option now defaults to null on Darwin because
  #   the GNU man from nixpkgs ships apropos/man -k and whatis/man -f binaries that don’t work on Darwin.
  #
  # It does not further explain why it does not work.
  # apropos and whatis do not work because they require an index to work.
  # And /usr/share/man is not indexed.
  # man-db comes with a config file with the following lines
  #   MANPATH_MAP  /usr/bin   /usr/share/man
  #   MANDB_MAP    /usr/share/man   /var/cache/man
  # The path /var/cache/man does not exist by default.
  programs.man.enable = true;
  # The default is false, but Fish turns this on.
  # That will make home-manager switch very slow on building the man-cache.
  # So we turn this off.
  programs.man.generateCaches = false;

  home.packages = with pkgs; [
    # The Linux man pages.
    # The entries may be irrelevant to macOS.
    man-pages

    # The POSIX man pages, in particular,
    # the package offers these sections:
    # - 0p: header files (like stdio.h)
    # - 1p: utilities (like sh, awk)
    # - 3p: library functions (like strftime)
    #
    # If you want to access the man page of POSIX sh, you run
    #   man 1p sh
    #
    # In contrast, running
    #   man sh
    # will likely take you to /usr/share/man/man1/sh.1 on macOS.
    #
    # To list all available variants, run
    #   man -aw sh
    # On my system, it prints
    #   /usr/share/man/man1/sh.1
    #   /Users/louischan/.nix-profile/share/man/man1p/sh.1p.gz
    man-pages-posix
  ];
}
