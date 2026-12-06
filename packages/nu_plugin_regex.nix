{
  rustPlatform,
  fetchFromGitHub,
  lib,
}:
# This plugin is authored by a core maintainer of Nushell.
rustPlatform.buildRustPackage {
  pname = "nu_plugin_regex";
  version = "0.26.0-unstable-2026-11-18";
  src = fetchFromGitHub {
    owner = "fdncred";
    repo = "nu_plugin_regex";
    rev = "a4294f7826497f0bb70f826c4f0a58c7f63ed302";
    hash = "sha256-ngacVLAL3kX+56bV6qGTL9KcTruhqctYF41e20joYsQ=";
  };
  doCheck = false;
  cargoHash = "sha256-BxSdTu8EN6luMAFkjrudlQj5d/MAAQUwoUAf2+ndiBY=";
  meta = {
    description = "Nushell plugin to search text with regular expressions.";
    homepage = "https://github.com/fdncred/nu_plugin_regex";
    license = lib.licenses.mit;
    mainProgram = "nu_plugin_regex";
  };
}
