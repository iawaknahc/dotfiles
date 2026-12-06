{
  stdenvNoCC,
  fetchFromGitHub,
}:
stdenvNoCC.mkDerivation {
  pname = "librime-lua";
  version = "lua-dev-build-17-unstable-2026-11-29";
  src = fetchFromGitHub {
    owner = "hchunhui";
    repo = "librime-lua";
    rev = "40a921789af817afbd8691a2f2a08b63812f1cc0";
    hash = "sha256-pUQQlKGfCMre65FZhiTRg6oO4WeBluaJyXNlGAwHuFY=";
  };
  installPhase = ''
    runHook preInstall
    install -Dm644 -t $out/share/librime-lua/ \
      ./contrib/librime.lua
    runHook postInstall
  '';
}
