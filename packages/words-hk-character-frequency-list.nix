{
  stdenvNoCC,
  fetchurl,
}:
stdenvNoCC.mkDerivation {
  pname = "words-hk-character-frequency-list";
  # Version is determined in justfile.
  # Do not edit manually.
  # When this package fails to build due to hash mismatch, do the following
  # 1. Visit https://words.hk/faiman/analysis/charcount/
  # 2. Note the last update date.
  # 3. Update the date in justfile
  # 4. Re-run the justfile recipe to update this package.
  version = "2026-11-29";
  src = fetchurl {
    # Homepage: https://words.hk/faiman/analysis/charcount/
    # License: Public Domain
    url = "https://words.hk/faiman/analysis/charcount.csv";
    hash = "sha256-62DFIQ57GW+A6+/Ro3A0t16uV8RgL7pKl9wTVCm816Q=";
  };
  dontUnpack = true;
  # The first line is "Source,https://words.hk/faiman/analysis/charcount/", which is not an entry.
  buildPhase = ''
    runHook preBuild
    tail -n +2 <$src >./words-hk-character-frequency-list.csv
    runHook postBuild
  '';
  installPhase = ''
    runHook preInstall
    install -Dm644 -t $out/share/words-hk-character-frequency-list/ \
      ./words-hk-character-frequency-list.csv
    runHook postInstall
  '';
}
