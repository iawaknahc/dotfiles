{
  rustPlatform,
  fetchFromGitHub,
  lib,
}:
# This plugin is authored by a core maintainer of Nushell.
# This plugin is based on https://github.com/BurntSushi/jiff
# which in turn is based on EMCAScript Temporal,
# which in turn is based on ISO 8601.
#
# Therefore, ISO 8601 notation is used.
rustPlatform.buildRustPackage {
  pname = "nu_plugin_dt";
  version = "0.3.0-unstable-2026-11-30";
  src = fetchFromGitHub {
    owner = "fdncred";
    repo = "nu_plugin_dt";
    rev = "e86677e08218398df05a08f454c9c74739dacd51";
    hash = "sha256-rRB4KWWdJNvogHbv+fpsyi1gDVeXef2sH5fk8EEdfLs=";
  };
  doCheck = false;
  cargoHash = "sha256-dO1x+pWWa1oFpmIqI5fPo2avXvZqAi3GItn+uZEQSWY=";
  meta = {
    description = "A nushell datetime plugin that uses the jiff crate ";
    homepage = "https://github.com/fdncred/nu_plugin_dt";
    license = lib.licenses.mit;
    mainProgram = "nu_plugin_dt";
  };
}
