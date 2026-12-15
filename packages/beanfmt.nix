{
  rustPlatform,
  fetchFromGitHub,
  lib,
}:
rustPlatform.buildRustPackage rec {
  pname = "beanfmt";
  version = "0.12.0";
  src = fetchFromGitHub {
    owner = "Xm798";
    repo = "beanfmt";
    tag = "v${version}";
    hash = "sha256-ZQw/fY0TCvFLaTwqICM2nWQQ8gGs8NuX2qfnkRvSfbY=";
  };
  cargoHash = "sha256-sMyMmzAND1jLB12U0JbyxyTWlWfXySXiZkerh9/8QGk=";
  meta = {
    description = "Beancount file formatter with CJK support";
    homepage = "https://github.com/Xm798/beanfmt";
    license = lib.licenses.mit;
    mainProgram = "beanfmt";
  };
}
