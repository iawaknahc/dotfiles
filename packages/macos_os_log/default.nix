{
  lib,
  stdenv,
}:
stdenv.mkDerivation {
  name = "macos_os_log";

  src = ./main.c;
  dontUnpack = true;

  buildPhase = ''
    runHook preBuild
    $CC -O2 -Wall -Wextra -Werror -o macos_os_log $src
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p $out/bin
    cp macos_os_log $out/bin/macos_os_log
    runHook postInstall
  '';

  meta = {
    description = "Run a program with its stdout and stderr sent to the macOS unified log";
    mainProgram = "macos_os_log";
    platforms = lib.platforms.darwin;
  };
}
