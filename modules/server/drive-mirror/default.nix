{
  config,
  lib,
  pkgs,
  ...
}:

let
  # drive-mirror-login writes it, so the google token never enters the repository
  credentials = "/var/lib/drive-mirror/rclone.conf";
  source = "${config.services.nextcloud.home}/data/lucas/files";
  metricDirectory = "/var/lib/pi5-metrics";

  login = pkgs.writeShellApplication {
    name = "drive-mirror-login";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.rclone
    ];
    text = ''
      if [ "$(id -u)" -ne 0 ]; then
        echo "run drive-mirror-login with sudo" >&2
        exit 1
      fi
      read -rp "Google OAuth client ID: " id
      read -rsp "Google OAuth client secret: " secret
      echo
      umask 077
      new=$(mktemp ${credentials}.XXXXXX)
      trap 'rm -f "$new"' EXIT
      # with the drive.file scope rclone sees only the files that it created
      printf '[drive]\ntype = drive\nscope = drive.file\nclient_id = %s\nclient_secret = %s\n' "$id" "$secret" > "$new"
      rclone --config "$new" --auto-confirm config reconnect drive:
      rclone --config "$new" lsd drive: > /dev/null
      mv "$new" ${credentials}
      echo "Signed in. Start the first copy with: sudo systemctl start --no-block drive-mirror"
    '';
  };
in
{
  environment.systemPackages = [ login ];

  systemd.tmpfiles.rules = [
    "d ${dirOf credentials} 0700 root root -"
    # its creation time starts the overdue clock until the first successful copy
    "f ${metricDirectory}/drive-mirror-start.prom 0644 root root -"
  ];

  systemd.services.drive-mirror = {
    description = "Mirror Nextcloud to Google Drive";
    wants = [ "network-online.target" ];
    # a backup that is still running finishes first
    after = [
      "network-online.target"
      "restic-backups-b2.service"
    ];
    unitConfig.ConditionPathExists = credentials;
    startAt = "11:00";
    # rclone saves refreshed tokens, so it needs a writable copy of the credential
    script = ''
      ${lib.getExe' pkgs.coreutils "install"} -m 0600 "$CREDENTIALS_DIRECTORY/rclone.conf" "$RUNTIME_DIRECTORY/rclone.conf"
      exec ${lib.getExe pkgs.rclone} sync ${source} "drive:Nextcloud Mirror" \
        --config "$RUNTIME_DIRECTORY/rclone.conf" \
        --exclude .DS_Store \
        --create-empty-src-dirs \
        --fast-list \
        --track-renames \
        --stats 10m \
        --stats-one-line \
        --log-level NOTICE \
        --stats-log-level NOTICE
    '';
    serviceConfig = {
      Type = "oneshot";
      DynamicUser = true;
      SupplementaryGroups = [ "nextcloud" ];
      LoadCredential = "rclone.conf:${credentials}";
      RuntimeDirectory = "drive-mirror";
      RuntimeDirectoryMode = "0700";
      CacheDirectory = "drive-mirror";
      Environment = [ "XDG_CACHE_HOME=%C/drive-mirror" ];
      Nice = 19;
      IOSchedulingClass = "idle";
      # the metrics folder belongs to root
      ExecStopPost = "+${pkgs.writeShellScript "drive-mirror-metrics" ''
        set -eu
        cd ${metricDirectory}
        if [ "$SERVICE_RESULT" = success ]; then
          echo "pi5_drive_mirror_last_success_timestamp_seconds $(${lib.getExe' pkgs.coreutils "date"} +%s)" > drive-mirror-success.tmp
          ${lib.getExe' pkgs.coreutils "mv"} drive-mirror-success.tmp drive-mirror-success.prom
          success=1
        else
          success=0
        fi
        echo "pi5_drive_mirror_last_run_success $success" > drive-mirror-result.tmp
        ${lib.getExe' pkgs.coreutils "mv"} drive-mirror-result.tmp drive-mirror-result.prom
      ''}";
    };
  };

  systemd.timers.drive-mirror.timerConfig.Persistent = true;
}
