{ lib, pkgs, ... }:

let
  server = pkgs.callPackage ./server.nix { };
  dataDir = "/var/lib/beeper-server";
in
{
  nixpkgs.config.allowUnfreePackages = [ "beeper-server" ];
  home-manager.users.lucas.home.packages = [ (pkgs.callPackage ./package.nix { }) ];

  users.groups.beeper-server = { };
  users.users.beeper-server = {
    isSystemUser = true;
    group = "beeper-server";
    home = dataDir;
  };

  systemd.services.beeper-server = {
    description = "Headless Beeper Server";
    wantedBy = [ "multi-user.target" ];
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];
    # the server extracts its bundled runtime on the first start after an update
    path = [
      pkgs.gnutar
      pkgs.gzip
    ];
    environment = {
      HOME = dataDir;
      BEEPER_SERVER_DATA_DIR = dataDir;
    };
    serviceConfig = {
      User = "beeper-server";
      Group = "beeper-server";
      StateDirectory = "beeper-server";
      StateDirectoryMode = "0700";
      UMask = "0077";
      ExecStart = "${lib.getExe server} --host=127.0.0.1 --port=23373 --data-dir=${dataDir} --server-env=production";
      Restart = "on-failure";
      RestartSec = 5;
      PrivateTmp = true;
      NoNewPrivileges = true;
      ProtectHome = true;
      ProtectSystem = "strict";
    };
  };

  services.restic.backups.b2 = {
    paths = [ dataDir ];
    # the account and bridge databases must come from the same point in time
    stopUnits = [ "beeper-server.service" ];
    exclude = [
      "${dataDir}/.cache"
      "${dataDir}/logs"
      "${dataDir}/sdk-tmp"
      "${dataDir}/*.log"
    ];
  };
}
