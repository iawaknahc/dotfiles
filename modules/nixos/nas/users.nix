{ ... }:
{
  users.users.git = {
    isNormalUser = true;
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAID10oX/o5t2FBc/DYIQMLqpmUYzFMiGebCtYCG0B1ik+ openpgp:0x5B63D933"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIN3opWuBzTz2QCtyVnmuI/bot5I43n89AvQPtgYx0MzE louischan@louischan-m4"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKSFHzYyI85Js0DPzpSi8LfYiCjzc6XweR51g/l4Cinz secure-shellfish@louischan-16-pro"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDpn/LpJlYr52a2YWyBExP2S7MQVv+5VDWnbEn4DBtRG working-copy@louischan-16-pro"
    ];
  };

  users.users.nixos = {
    isNormalUser = true;
    extraGroups = [
      "wheel"
      "networkmanager"
    ];
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAID10oX/o5t2FBc/DYIQMLqpmUYzFMiGebCtYCG0B1ik+ openpgp:0x5B63D933"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIN3opWuBzTz2QCtyVnmuI/bot5I43n89AvQPtgYx0MzE louischan@louischan-m4"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKSFHzYyI85Js0DPzpSi8LfYiCjzc6XweR51g/l4Cinz secure-shellfish@louischan-16-pro"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDpn/LpJlYr52a2YWyBExP2S7MQVv+5VDWnbEn4DBtRG working-copy@louischan-16-pro"
    ];
  };
}
