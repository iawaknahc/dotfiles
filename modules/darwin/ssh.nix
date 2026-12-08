{ ... }:
{
  # As of macOS 27.2.1, it ships /etc/ssh/ssh_config.
  # Most of the lines in /etc/ssh/ssh_config are commented, except one
  #   Include /etc/ssh/ssh_config.d/*
  #
  # The contents of /etc/ssh/ssh_config.d/100-macos.conf is
  #   Host *
  #     SendEnv LANG LC_*
  #     Include /etc/ssh/crypto.conf
  #
  # By default, /etc/ssh/crypto.conf is a symlink pointing to crypto/apple.conf
  # That is /etc/ssh/crypto/apple.conf
  # The contents of /etc/ssh/crypto/apple.conf is
  #   Ciphers ^aes128-gcm@openssh.com,aes256-gcm@openssh.com
  #   KexAlgorithms ^ecdh-sha2-nistp256
  #   MACs ^hmac-sha2-256-etm@openssh.com,hmac-sha2-256
  #
  # The problematic line is KexAlgorithms.
  # It flavors non-post-quantum key exchange.
  # Because it sets KexAlgorithms, it also suppresses OpenSSH's
  # warning on using non-post-quantum key exchange.
  # The warning only appears when KexAlgorithms is not set.
  # See https://github.com/openssh/openssh-portable/blob/V_10_6_P2/sshconnect.c#L1665
  #
  # The solution here is to use nix-darwin to replace the file /etc/ssh/crypto/apple.conf
  # with an empty file.
  environment.etc."ssh/crypto.conf" = {
    text = ''
      # Managed by nix-darwin.
      # This file is intentionally empty.
      # See the comment in the Nix file for details.
    '';
    knownSha256Hashes = [
      "5a82cb581bd572c93158ef75831805bc23aa07580bc7f019ff30fe42bb582ac2"
    ];
  };
}
