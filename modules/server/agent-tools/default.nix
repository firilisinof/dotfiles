{
  config,
  lib,
  pkgs,
  ...
}:

let
  password = config.sops.secrets."gog/keyring-password";
  # only gog needs the key, including when started outside a login shell
  gog = pkgs.writeShellApplication {
    name = "gog";
    text = ''
      umask 077
      GOG_KEYRING_PASSWORD=$(<${lib.escapeShellArg password.path})
      : "''${GOG_KEYRING_PASSWORD:?empty gog keyring password}"
      export GOG_KEYRING_PASSWORD GOG_KEYRING_BACKEND=file
      exec ${lib.getExe pkgs.gogcli} "$@"
    '';
  };
in
{
  sops.secrets."gog/keyring-password".owner = "lucas";
  home-manager.users.lucas.home.packages = [
    gog
    pkgs.jq
  ];
}
