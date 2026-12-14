{
  config,
  lib,
  pkgs,
  ...
}:

let
  user = config.users.users.lucas;
  vault = "${user.home}/vaults/personal";
  ob = lib.getExe pkgs.obsidian-headless;
in
{
  nixpkgs.config.allowUnfreePackages = [ "obsidian-headless" ];
  systemd.tmpfiles.rules = [ "d ${vault} 0700 lucas ${user.group} -" ];
  services.restic.backups.b2.paths = [ vault ];

  home-manager.users.lucas = {
    home.packages = [ pkgs.obsidian-headless ];
    systemd.user.services.obsidian-sync = {
      Unit.Description = "Obsidian Sync for the personal vault";
      Install.WantedBy = [ "default.target" ];
      Service = {
        WorkingDirectory = vault;
        # skip startup until the user links this directory with ob sync-setup
        ExecCondition = "${ob} sync-status --json";
        ExecStart = "${ob} sync --continuous";
        StandardOutput = "null";
        UMask = "0077";
        Restart = "on-failure";
        RestartSec = 30;
        NoNewPrivileges = true;
      };
    };
  };
}
