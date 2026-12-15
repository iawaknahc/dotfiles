{
  rustPlatform,
  fetchFromGitHub,
  lib,
}:
rustPlatform.buildRustPackage rec {
  pname = "beancount-format";
  version = "0.2.2";
  src = fetchFromGitHub {
    owner = "trim21";
    repo = "beancount-format";
    tag = "v${version}";
    hash = "sha256-blVxEiFWmRl8hLTMIX/JrAZi9Rd8bKmrQPYCJObwGEQ=";
  };
  cargoHash = "sha256-ROm97txL7bTVEwyTW/cUfz5KKS900ukuHNLXXrlvu20=";
  # The repository is a Cargo workspace.
  # Only build the CLI crate, not the Python bindings or the dprint plugin.
  cargoBuildFlags = [
    "--package"
    "beancount-formatter-cli"
  ];
  cargoTestFlags = [
    "--package"
    "beancount-formatter-cli"
  ];
  meta = {
    description = "Beancount formatter";
    homepage = "https://github.com/trim21/beancount-format";
    license = lib.licenses.mit;
    mainProgram = "beancount-format";
  };
}
