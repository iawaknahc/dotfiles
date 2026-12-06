{
  stdenvNoCC,
  fetchFromGitHub,
}:
stdenvNoCC.mkDerivation {
  pname = "rime-cangjie";
  version = "0-unstable-2026-10-30";
  src = fetchFromGitHub {
    owner = "rime";
    repo = "rime-cangjie";
    rev = "fcb3d7dd94ac1304663d575727d24d8107f6b082";
    hash = "sha256-NO5BYFew4vb3LemJARAU6IEhZg9aDh9i4PvopxJLOaI=";
  };
  installPhase = ''
    runHook preInstall
    install -Dm644 -t $out/share/rime-cangjie/ \
      ./*.dict.yaml \
      ./*.schema.yaml
    runHook postInstall
  '';
}
