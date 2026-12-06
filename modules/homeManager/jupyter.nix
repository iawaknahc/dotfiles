{ pkgs, config, ... }:
{
  mypython.packages = [
    (
      python-pkgs: with python-pkgs; [
        ipython
        jupyter-core
        jupyter-console
        # notebook somehow depends on json5
        # Thus, json5 has to be installed here, not in home.packages.
        # Otherwise, there would be symlink clash in ~/.nix-profile/bin
        notebook
        json5

        # Jupyter kernels
        # string.<Tab> will NOT show the functions under string.
        # Instead, it show functions in the global namespace.
        # So it is not very useful.
        ilua
      ]
    )
  ];

  home.packages = with pkgs; [
    # Jupyter kernels
    # Invoking iruby will immediately exit with 2.
    # jupyter console --kernel=ruby is fine though.
    iruby

    # import "fmt"
    # fmt.<Tab> and it will crash.
    # So it is not usable at all.
    # Consider using https://github.com/janpfeifer/gonb
    # pkgs.gophernotes
  ];

  home.file."Library/Jupyter/kernels/ruby/kernel.json".text = builtins.toJSON {
    language = "ruby";
    display_name = "Ruby";
    argv = [
      "${config.home.profileDirectory}/bin/iruby"
      "kernel"
      "{connection_file}"
    ];
  };

  home.file."Library/Jupyter/kernels/lua/kernel.json".text = builtins.toJSON {
    language = "lua";
    display_name = "Lua";
    argv = [
      "${config.home.profileDirectory}/bin/python3"
      "-m"
      "ilua.app"
      "-c"
      "{connection_file}"
    ];
  };
}
