{
  lib,
  stdenvNoCC,
  fetchurl,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "beeper-cli";
  version = "0.6.4";

  src = fetchurl {
    url = "https://github.com/beeper/cli/releases/download/v${finalAttrs.version}/beeper-cli-${finalAttrs.version}-linux-arm64.tar.gz";
    hash = "sha256-xDzv0GDa5i7sExynZP77bkZzOcgatSdZm5bTI2TgMzk=";
  };

  sourceRoot = ".";
  # the Bun executable carries the CLI payload after its ELF sections
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 bin/beeper "$out/bin/beeper"
    runHook postInstall
  '';

  meta = {
    description = "Command-line client for Beeper chats";
    homepage = "https://github.com/beeper/cli";
    license = lib.licenses.mit;
    mainProgram = "beeper";
    platforms = [ "aarch64-linux" ];
  };
})
