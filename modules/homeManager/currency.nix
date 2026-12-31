{
  config,
  lib,
  pkgs,
  ...
}:
{
  launchd.agents.currency-exchange-rate = {
    enable = true;
    config = {
      Program = "${pkgs.macos_os_log}/bin/macos_os_log";
      ProgramArguments = [
        "currency-exchange-rate"
        # launchd does not have the Nix profile in PATH,
        # so the script's `#!/usr/bin/env python3` shebang cannot be relied on.
        (lib.getExe pkgs.python3)
        "${./my-scripts/bin/currency-exchange-rate-gen.py}"
        # launchd does not expand ~.
        "${config.xdg.stateHome}/currency/exchange_rates.json"
      ];
      StartCalendarInterval = [
        {
          Hour = 9;
          Minute = 0;
        }
        {
          Hour = 21;
          Minute = 0;
        }
      ];
    };
  };
}
