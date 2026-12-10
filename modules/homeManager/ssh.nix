{ pkgs, ... }:
let
  yubikey = {
    IdentityAgent = "~/.gnupg/S.gpg-agent.ssh";
    IdentityFile = "~/.ssh/gpg-keygrip-872696EE25796294DD3A8FEDD7BCC1000547C307.pub";
  };
  git = {
    IdentityAgent = "SSH_AUTH_SOCK";
    IdentityFile = "~/.ssh/id_ed25519";
  };
in
{
  programs.ssh.enable = true;
  programs.ssh.package = pkgs.openssh;
  programs.ssh.enableDefaultConfig = false;

  home.file.".ssh/gpg-keygrip-872696EE25796294DD3A8FEDD7BCC1000547C307.pub".text = ''
    ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAID10oX/o5t2FBc/DYIQMLqpmUYzFMiGebCtYCG0B1ik+ openpgp:0x5B63D933
  '';

  # The ssh config here has a specific style.
  #
  # There are 3 kinds of blocks.
  # 1. Match final all.
  #    This block specifies the default values I want to apply.
  # 2. Host blocks.
  #    Host blocks specify Hostname rewrite.
  #    They allow me to write short hostname in the commandline.
  # 3. Match final blocks.
  #    Match final blocks are expected to be non-overlapping.
  #    They typically match the resolved Hostname, and optionally User.
  #    The primary use case is to specify configuration
  #    specific to a particular Hostname, and configuration
  #    specific to a particular User on a particular Hostname.
  #
  # The upside of this convention is that
  # The ordering imposed by Nix no longer matters.
  # The Host blocks set HostName,
  # and the non-overlapping Match final blocks
  # match on the resolved Hostname.

  # "*" is treated specially as home-manager.
  # It will be taken out from the sorting, and put at the end.
  # We specify header so that the actually written block
  # is "Match final all", to match the block applied
  # only in the final pass at the end.
  programs.ssh.settings."*" = {
    header = "Match final all";
    IdentitiesOnly = true;
    IdentityAgent = "none";
    IdentityFile = "none";
  };

  programs.ssh.settings."Host home-openwrt router 192.168.1.1" = {
    Hostname = "home-openwrt.tail78d407.ts.net";
  };

  programs.ssh.settings."Host nas" = {
    Hostname = "nas.tail78d407.ts.net";
  };

  programs.ssh.settings."Match final host home-openwrt.tail78d407.ts.net" = {
    User = "root";
  }
  // yubikey;
  programs.ssh.settings."Match final host nas.tail78d407.ts.net" = {
    SendEnv = [ "LS_COLORS" ];
  };
  programs.ssh.settings."Match final host github.com user git" = git;
  programs.ssh.settings."Match final host nas.tail78d407.ts.net user git" = git;
  programs.ssh.settings."Match final host nas.tail78d407.ts.net user nixos" = yubikey;
}
