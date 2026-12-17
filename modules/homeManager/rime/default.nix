{ pkgs, ... }:
let
  rimeUserDirectory = "Library/Rime";
  predict-db = pkgs.stdenvNoCC.mkDerivation {
    pname = "rime-predict-db-words-hk-word-frequency-list";
    version = pkgs.words-hk-word-frequency-list.version;
    src = pkgs.words-hk-word-frequency-list;
    nativeBuildInputs = [
      pkgs.python3
      pkgs.librime
    ];
    buildPhase = ''
      runHook preBuild
      python3 ${../my-scripts/bin/rime-predict-prepare-words-hk.py} <$src/share/words-hk-word-frequency-list/words-hk-word-frequency-list.csv >./predict.tsv
      rime_build_predict <./predict.tsv
      runHook postBuild
    '';
    installPhase = ''
      runHook preInstall
      mkdir -p $out/share/rime-predict-db-words-hk-word-frequency-list
      cp ./predict.tsv $out/share/rime-predict-db-words-hk-word-frequency-list/
      cp ./predict.db $out/share/rime-predict-db-words-hk-word-frequency-list/
      runHook postInstall
    '';
  };
  rime-unicode-cjk-extension-filter-lua = pkgs.stdenvNoCC.mkDerivation {
    pname = "rime-unicode-cjk-extension-filter-lua";
    version = pkgs.words-hk-character-frequency-list.version;
    src = pkgs.words-hk-character-frequency-list;
    nativeBuildInputs = [
      pkgs.python3
    ];
    buildPhase = ''
      runHook preBuild
      python3 ${../my-scripts/bin/rime-unicode-cjk-extension-filter-prepare.py} <$src/share/words-hk-character-frequency-list/words-hk-character-frequency-list.csv >./rime_unicode_cjk_extension_filter.lua
      runHook postBuild
    '';
    installPhase = ''
      runHook preInstall
      mkdir -p $out/share/rime-unicode-cjk-extension-filter-lua
      cp ./rime_unicode_cjk_extension_filter.lua $out/share/rime-unicode-cjk-extension-filter-lua/
      runHook postInstall
    '';
  };
  vocabulary-txt-words-hk = pkgs.stdenvNoCC.mkDerivation {
    pname = "rime-vocabulary-txt-words-hk-word-frequency-list";
    version = pkgs.words-hk-word-frequency-list.version;
    src = pkgs.words-hk-word-frequency-list;
    nativeBuildInputs = [
      pkgs.python3
    ];
    buildPhase = ''
      runHook preBuild
      python3 ${../my-scripts/bin/rime-vocabulary-prepare-words-hk.py} <$src/share/words-hk-word-frequency-list/words-hk-word-frequency-list.csv >./vocabulary.txt
      runHook postBuild
    '';
    installPhase = ''
      runHook preInstall
      mkdir -p $out/share/rime-vocabulary-txt-words-hk-word-frequency-list
      cp ./vocabulary.txt $out/share/rime-vocabulary-txt-words-hk-word-frequency-list/
      runHook postInstall
    '';
  };
  unicode-tsv = (
    pkgs.stdenvNoCC.mkDerivation {
      name = "unicode.sqlite3";
      nativeBuildInputs = with pkgs; [
        ucdxml-ucd-nounihan-flat
        UAX44-ucd
        UTS51-emoji
        cldr-json
        python3
      ];
      src = ../unicode;

      installPhase = ''
        mkdir -p $out/share/unicode
        python3 ./build_sqlite.py \
          ${pkgs.ucdxml-ucd-nounihan-flat}/share/unicode/${pkgs.ucdxml-ucd-nounihan-flat.version} \
          ${pkgs.UAX44-ucd}/share/unicode/${pkgs.UAX44-ucd.version} \
          ${pkgs.UTS51-emoji}/share/unicode/${pkgs.UTS51-emoji.version} \
          ${pkgs.cldr-json}/share/cldr-json/${pkgs.cldr-json.version} \
          $out/share/unicode/unicode.sqlite3 \
          $out/share/unicode/unicode.tsv
      '';
    }
  );

  # Dump all dictionaries of pkgs.opencc to text,
  # for the custom OpenCC configurations in ./runtime/opencc.
  opencc-txt = pkgs.stdenvNoCC.mkDerivation {
    pname = "opencc-txt";
    version = pkgs.opencc.version;
    src = pkgs.opencc;
    nativeBuildInputs = [
      pkgs.opencc
    ];
    buildPhase = ''
      runHook preBuild
      mkdir -p ./opencc-txt
      for ocd2 in $src/share/opencc/*.ocd2; do
        opencc_dict --input $ocd2 --output ./opencc-txt/$(basename $ocd2 .ocd2).txt --from ocd2 --to text
      done
      runHook postBuild
    '';
    installPhase = ''
      runHook preInstall
      mkdir -p $out/share/opencc-txt
      cp --recursive --no-target-directory ./opencc-txt/. $out/share/opencc-txt/
      runHook postInstall
    '';
  };
in
{
  home.packages = with pkgs; [
    librime-lua-typedef
    busted-typedef
    luassert-typedef
    rime-cantonese
    librime
    words-hk-word-frequency-list
    words-hk-character-frequency-list
    predict-db
    rime-unicode-cjk-extension-filter-lua
    cangjie5-rime
    unicode-tsv
  ];

  home.file."${rimeUserDirectory}" = {
    source = ./runtime;
    recursive = true;
  };

  home.file."${rimeUserDirectory}/cangjie5_hk.dict.yaml".source =
    "${pkgs.cangjie5-rime}/share/cangjie5-rime/cangjie5_hk.dict.yaml";

  home.file."${rimeUserDirectory}/jyut6ping3.chars.dict.yaml".source =
    "${pkgs.rime-cantonese}/share/rime-cantonese/jyut6ping3.chars.dict.yaml";
  home.file."${rimeUserDirectory}/jyut6ping3.words.dict.yaml".source =
    "${pkgs.rime-cantonese}/share/rime-cantonese/jyut6ping3.words.dict.yaml";
  home.file."${rimeUserDirectory}/jyut6ping3.phrase.dict.yaml".source =
    "${pkgs.rime-cantonese}/share/rime-cantonese/jyut6ping3.phrase.dict.yaml";
  home.file."${rimeUserDirectory}/jyut6ping3.lettered.dict.yaml".source =
    "${pkgs.rime-cantonese}/share/rime-cantonese/jyut6ping3.lettered.dict.yaml";
  home.file."${rimeUserDirectory}/jyut6ping3.maps.dict.yaml".source =
    "${pkgs.rime-cantonese}/share/rime-cantonese/jyut6ping3.maps.dict.yaml";

  # The upstream jyut6ping3.dict.yaml uses eassy-cantonese.txt.
  # As of 2026-11-03, it has the following entries:
  # 咁 2225030
  # 噉 2225119
  # So 噉 is used instead of 咁 because it has a higher weight.
  # While in https://words.hk/faiman/analysis/existingwordcount.csv (2026-03-30) it has the following entries:
  # 咁,18512
  # 噉,898
  # which is more correct in my opinion.
  # So we replace jyut6ping3.dict.yaml by pointing `vocabulary` to the one
  # generated by words.hk dataset.
  home.file."${rimeUserDirectory}/vocabulary-words-hk.txt".source =
    "${vocabulary-txt-words-hk}/share/rime-vocabulary-txt-words-hk-word-frequency-list/vocabulary.txt";
  home.file."${rimeUserDirectory}/predict.db".source =
    "${predict-db}/share/rime-predict-db-words-hk-word-frequency-list/predict.db";
  home.file."${rimeUserDirectory}/lua/unicode_cjk_extension_filter_data.lua".source =
    "${rime-unicode-cjk-extension-filter-lua}/share/rime-unicode-cjk-extension-filter-lua/rime_unicode_cjk_extension_filter.lua";
  home.file."${rimeUserDirectory}/unicode.tsv".source = "${unicode-tsv}/share/unicode/unicode.tsv";

  home.file."${rimeUserDirectory}/opencc" = {
    source = "${opencc-txt}/share/opencc-txt";
    recursive = true;
  };
}
