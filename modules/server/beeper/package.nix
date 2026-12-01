{
  lib,
  stdenv,
  fetchurl,
  makeWrapper,
  patchelf,
  python3,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "beeper-cli";
  version = "0.6.4";

  src = fetchurl {
    url = "https://github.com/beeper/cli/releases/download/v${finalAttrs.version}/beeper-cli-${finalAttrs.version}-linux-arm64.tar.gz";
    hash = "sha256-xDzv0GDa5i7sExynZP77bkZzOcgatSdZm5bTI2TgMzk=";
  };

  sourceRoot = ".";
  nativeBuildInputs = [
    makeWrapper
    patchelf
  ];
  # stripping the Bun executable would discard its embedded application
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 bin/beeper "$out/libexec/beeper"
    patchelf --set-interpreter "$(cat "$NIX_CC/nix-support/dynamic-linker")" "$out/libexec/beeper"

    # unpack once so all agents use the same patched copy of the bundled CLI
    export HOME="$TMPDIR/home"
    export BEEPER_CLI_BINARY_CACHE_DIR="$out/lib/beeper"
    mkdir -p "$HOME"
    "$out/libexec/beeper" --version
    cd "$BEEPER_CLI_BINARY_CACHE_DIR"/*/dist

    # release 0.6.4 calls the old login and verification namespaces in its bundled SDK
    substituteInPlace lib/setup-login.js \
      --replace-fail 'client.app.login.' 'client.app.setup.'
    for file in lib/app-state.js commands/verify/{approve,cancel,qr-confirm,qr-scan,sas,sas-confirm,start}.js; do
      substituteInPlace "$file" --replace-fail 'client.app.verifications.' 'client.app.setup.verifications.'
    done
    for file in commands/verify/{recovery-key,reset-recovery-key}.js; do
      substituteInPlace "$file" --replace-fail 'client.app.login.verification.' 'client.app.setup.'
    done

    # a confirmed comparison can remain in availableActions until the peer catches up
    patch -p1 < ${./verification.patch}

    makeWrapper "$out/libexec/beeper" "$out/bin/beeper" \
      --set BEEPER_CLI_BINARY_CACHE_DIR "$BEEPER_CLI_BINARY_CACHE_DIR"
    runHook postInstall
  '';

  doInstallCheck = true;
  nativeInstallCheckInputs = [ python3 ];
  installCheckPhase = ''
    runHook preInstallCheck
    python3 ${./test-login.py} "$out/bin/beeper"
    runHook postInstallCheck
  '';

  meta = {
    description = "Command-line client for Beeper chats";
    homepage = "https://github.com/beeper/cli";
    license = lib.licenses.mit;
    mainProgram = "beeper";
    platforms = [ "aarch64-linux" ];
  };
})
