{
  inputs,
  pkgs,
  config,
  ...
}:
{
  imports = [ inputs.sops-nix.homeManagerModules.sops ];
  config = {
    home.packages = with pkgs; [ sops ];
    sops.defaultSopsFile = ../../secrets/secrets.yaml;
    sops.defaultSopsFormat = "yaml";

    # The following two options are mutually exclusive.
    # I have no idea why they are mutually exclusive.
    # The simplest workaround for me is not to specify sops.gnupg.home.
    # We decided to switch to Age so we just ask SOPS to use the Age key to decrypt.
    sops.age.keyFile = "${config.xdg.configHome}/sops/age/keys.txt";
    # sops.gnupg.home = config.programs.gpg.homedir;

    # The secrets are written to $HOME/.config/sops-nix/secrets
    # See https://github.com/Mic92/sops-nix?tab=readme-ov-file#use-with-home-manager
  };
}
