{
  config,
  lib,
  ...
}:
let
  hmConfig = config;
  passwordAccounts = lib.lists.filter (a: a.enable && a.x-password.enable) (
    lib.attrsets.attrValues config.accounts.email.accounts
  );
  passwordEnable = (builtins.length passwordAccounts) > 0;
in
{
  options = {
    accounts.email.accounts = lib.mkOption {
      type = lib.types.attrsOf (
        lib.types.submodule (
          { config, ... }:
          {
            options.x-password = {
              enable = lib.mkEnableOption "x-password";
              sopsPassword = lib.mkOption {
                type = lib.types.str;
              };
            };
            config = lib.mkIf config.x-password.enable {
              passwordCommand = "cat ${hmConfig.sops.defaultSymlinkPath}/${config.x-password.sopsPassword}";
            };
          }
        )
      );
    };
  };

  config = lib.mkIf passwordEnable {
    sops.secrets = lib.attrsets.listToAttrs (
      lib.lists.map (account: {
        name = account.x-password.sopsPassword;
        value = { };
      }) passwordAccounts
    );
  };
}
