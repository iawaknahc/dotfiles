{ ... }:
{
  users.users.nixos = {
    isNormalUser = true;
    extraGroups = [
      "wheel"
      "networkmanager"
    ];
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAID10oX/o5t2FBc/DYIQMLqpmUYzFMiGebCtYCG0B1ik+ openpgp:0x5B63D933"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIN3opWuBzTz2QCtyVnmuI/bot5I43n89AvQPtgYx0MzE louischan@louischan-m4"
      "ecdsa-sha2-nistp256 AAAAE2VjZHNhLXNoYTItbmlzdHAyNTYAAAAIbmlzdHAyNTYAAABBBFLVEcWjRQQI2wdYDAgHXEr8/kgkoAzL0UjkWs2fHvoyXRBQcf6mBDR+deAAklXaxP7nzi8EJI5mgC+L4RFuY8I= secure-shellfish@louischan-16-pro"
    ];
  };
}
