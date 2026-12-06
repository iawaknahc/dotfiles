{
  stdenvNoCC,
  fetchurl,
}:
stdenvNoCC.mkDerivation {
  pname = "words-hk-word-frequency-list";
  # Version is determined in justfile.
  # Do not edit manually.
  # When this package fails to build due to hash mismatch, do the following
  # 1. Visit https://words.hk/faiman/analysis/existingwordcount/
  # 2. Note the last update date.
  # 3. Update the date in justfile
  # 4. Re-run the justfile recipe to update this package.
  version = "2026-11-29";
  src = fetchurl {
    # Homepage: https://words.hk/faiman/analysis/existingwordcount/
    # License: Public Domain
    url = "https://words.hk/faiman/analysis/existingwordcount.csv";
    hash = "sha256-d+6rFNTNLwwJxoH2aHS+39Ix4X5E3eRQHRWfDcB7p9w=";
  };
  dontUnpack = true;
  # The first line is "Source,https://words.hk/faiman/analysis/existingwordcount/", which is not an entry.
  buildPhase = ''
    runHook preBuild
    tail -n +2 <$src >./words-hk-word-frequency-list.csv
    runHook postBuild
  '';
  installPhase = ''
    runHook preInstall
    install -Dm644 -t $out/share/words-hk-word-frequency-list/ \
      ./words-hk-word-frequency-list.csv
    runHook postInstall
  '';
}
