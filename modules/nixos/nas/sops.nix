{ pkgs, ... }:
{
  # sops by default use SSH key to decrypt if services.openssh.enable = true.
  # But we no longer rely on that behavior anymore.
  # Instead, we generate an age key manually.
  sops.age.keyFile = "/var/lib/sops-nix/keys.txt";
  sops.defaultSopsFile = ../../../secrets/secrets.yaml;
  sops.defaultSopsFormat = "yaml";
  environment.systemPackages = with pkgs; [
    sops
    age
  ];
}
