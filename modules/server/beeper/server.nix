{
  lib,
  stdenvNoCC,
  fetchurl,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "beeper-server";
  version = "4.3.366";

  src = fetchurl {
    url = "https://beeper-desktop.download.beeper.com/builds/beeper-server-${finalAttrs.version}-linux-arm64.tar.gz";
    hash = "sha512-XYNdGUuPt2hrMlBIN0vDHtkXv3+TgWWXYSBTsKDGQbZ4uU2hBCNh0OX6NrvZgVHDsfV7nfIhVnKYiDjMchlrhA==";
  };

  dontFixup = true;
  installPhase = ''
    runHook preInstall
    install -Dm755 beeper-server "$out/bin/beeper-server"
    runHook postInstall
  '';

  meta = {
    description = "Headless Beeper messaging server";
    homepage = "https://www.beeper.com";
    license = lib.licenses.unfree;
    mainProgram = "beeper-server";
    platforms = [ "aarch64-linux" ];
  };
})
