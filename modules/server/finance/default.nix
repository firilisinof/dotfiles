{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.finance;
  inherit (config.sops) secrets templates placeholder;
  user = "finance";
  directory = "/var/lib/finance";
  database = "${directory}/book.sqlite";
  executable = lib.getExe pkgs.finance;
  budget = templates."finance-ledger.toml".path;
  home = config.users.users.lucas.home;
  codexHome = "${home}/.local/share/finance-codex";
  cli = pkgs.writeShellApplication {
    name = "finance";
    runtimeInputs = lib.optional cfg.agent pkgs.codex;
    text = ''
      umask 007
      export FINANCE_CONFIG="''${FINANCE_CONFIG:-${budget}}"
      ${lib.optionalString cfg.agent ''
        export FINANCE_CODEX_HOME=${lib.escapeShellArg codexHome}
        ${lib.optionalString (
          cfg.contextFile != null
        ) "export FINANCE_AGENT_CONTEXT=${lib.escapeShellArg cfg.contextFile}"}
      ''}
      exec ${executable} "$@"
    '';
  };
  # only the import service receives banking credentials
  importCredentials = [
    "import.toml:${secrets."finance/import".path}"
  ]
  ++ lib.optional cfg.enableBanking "signing.pem:${secrets."finance/signing-key".path}"
  ++ lib.optional cfg.pluggy "pluggy.json:${secrets."finance/pluggy".path}";
  common = {
    Type = "oneshot";
    Group = user;
    UMask = "0007";
    TimeoutStartSec = "15min";
    PrivateTmp = true;
    NoNewPrivileges = true;
    ProtectSystem = "strict";
    ReadWritePaths = [ directory ];
    ProtectKernelTunables = true;
    ProtectKernelModules = true;
    ProtectControlGroups = true;
    RestrictSUIDSGID = true;
    StandardOutput = "null";
  };
  reviewer = if cfg.agent then "${lib.getExe cli} agent --json" else "${executable} daily --json";
  # keep amounts and raw output out of the system journal
  daily = pkgs.writeShellApplication {
    name = "finance-daily";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.jq
    ];
    text = ''
      umask 077
      result="$(mktemp ${directory}/.daily.XXXXXXXX)"
      trap 'rm -f "$result"' EXIT
      status=0
      export FINANCE_CONFIG="$CREDENTIALS_DIRECTORY/ledger.toml"
      ${reviewer} ${lib.optionalString cfg.apply "--apply"} ${lib.optionalString cfg.notify "--notify"} >"$result" || status=$?
      summary=""
      trap 'rm -f "$result" ''${summary:+"$summary"}' EXIT
      # keep only this month's totals, never accounts or transactions. a failed
      # write leaves the old file and its old run_date, and keeps the exit status
      write_summary() {
        summary="$(mktemp "$STATE_DIRECTORY/.month.XXXXXXXX")" &&
          RUN_DATE="$(date -I)" jq "$@" >"$summary" &&
          mv -fT "$summary" "$STATE_DIRECTORY/month.json" ||
          echo "finance-daily: month summary not written" >&2
      }
      # exit 3 means the report is complete but Telegram delivery failed
      failed='{run_date: env.RUN_DATE, status: "failed", report_date: null, month: null}'
      if (( status != 0 && status != 3 )); then
        write_summary -n "$failed"
        exit "$status"
      fi
      if ! jq -e '(.summary | type == "string") and (.review | type == "array") and (.applied | type == "boolean")' "$result" >/dev/null; then
        write_summary -n "$failed"
        exit 1
      fi
      mv -fT "$result" ${directory}/latest.json
      write_summary '{
        run_date: env.RUN_DATE,
        status: (if .month then "ok" else "needs_review" end),
        report_date: .date,
        month: (.month | if . then {
          until,
          currencies: [.balances[] | {
            currency,
            left_cents: .current,
            spendable_cents: .spendable,
            expected_income_cents: .expected_income,
            expected_expenses_cents: .expected_expenses
          }]
        } else null end)
      }' ${directory}/latest.json
      exit "$status"
    '';
  };
in
{
  options.services.finance = {
    enable = lib.mkEnableOption "scheduled Finance imports and budget reviews";
    enableBanking = lib.mkEnableOption "Enable Banking signing credentials";
    pluggy = lib.mkEnableOption "Meu Pluggy credentials";
    apply = lib.mkEnableOption "verified writes to the budget";
    notify = lib.mkEnableOption "delivery to the existing Telegram chat";
    agent = lib.mkEnableOption "Codex review of private budget proposals before execution";
    contextFile = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "Private operator guidance read at runtime by the Finance reviewer.";
    };
    backup = lib.mkEnableOption "online backups after the first successful import";
    schedule = lib.mkOption {
      type = lib.types.str;
      default = "20:00 Europe/Paris";
      description = "Calendar schedule for the daily Finance import.";
    };
  };

  config = lib.mkMerge [
    {
      home-manager.users.lucas.home.packages = [ cli ] ++ lib.optional cfg.agent pkgs.codex;
      users.groups.${user} = { };
      users.users.${user} = {
        isSystemUser = true;
        group = user;
      };
      users.users.lucas.extraGroups = [ user ];
      systemd.tmpfiles.rules = [
        "d ${directory} 2770 ${user} ${user} - -"
        "f ${database}.lock 0660 ${user} ${user} - -"
      ];
      sops.secrets."finance/sheet-url".owner = "lucas";
      sops.secrets."finance/google-account" = { };
      sops.templates."finance-ledger.toml" = {
        owner = "lucas";
        content = ''
          database = "${database}"
          ${lib.optionalString cfg.agent "require_agent = true"}
          ${lib.optionalString cfg.notify ''telegram_file = "telegram.json"''}
          ${lib.optionalString cfg.enable placeholder."finance/budget"}
          [sheets]
          account = "${placeholder."finance/google-account"}"
          url_file = "${secrets."finance/sheet-url".path}"
          gog = "/etc/profiles/per-user/lucas/bin/gog"
        '';
      };
      services.restic.backups.b2.sqlite = lib.optionalAttrs cfg.backup {
        finance = {
          inherit user;
          path = database;
        };
      };
    }
    (lib.mkIf cfg.enable {
      assertions = [
        {
          assertion = cfg.enableBanking || cfg.pluggy;
          message = "Select at least one Finance bank provider.";
        }
      ];
      sops.secrets = {
        "finance/import" = { };
        "finance/budget" = { };
      }
      // lib.optionalAttrs cfg.enableBanking { "finance/signing-key" = { }; }
      // lib.optionalAttrs cfg.pluggy { "finance/pluggy" = { }; };
      sops.templates."finance-telegram.json" = lib.mkIf cfg.notify {
        content = builtins.toJSON {
          bot_token = placeholder."grafana/telegram-bot-token";
          chat_id = placeholder."grafana/telegram-chat-id";
        };
      };
      systemd.timers.finance-sync = {
        wantedBy = [ "timers.target" ];
        timerConfig = {
          OnCalendar = cfg.schedule;
          Persistent = true;
        };
      };
      systemd.services.finance-sync = {
        description = "Import bank transactions into Finance";
        after = [ "network-online.target" ];
        wants = [ "network-online.target" ];
        unitConfig.OnSuccess = "finance-daily.service";
        serviceConfig = common // {
          User = user;
          ProtectHome = true;
          LoadCredential = importCredentials;
          ExecStart = "${executable} --config %d/import.toml sync";
        };
      };
      systemd.services.finance-daily = {
        description = "Reconcile the budget using the existing Google login";
        serviceConfig = common // {
          # allow gog to persist OAuth refreshes under the existing login
          ReadWritePaths =
            common.ReadWritePaths ++ [ "-${home}/.config/gogcli" ] ++ lib.optional cfg.agent codexHome;
          User = "lucas";
          Environment = "HOME=${home}";
          # lucas reads this month's totals here without the finance group
          StateDirectory = "finance-summary";
          StateDirectoryMode = "0750";
          LoadCredential = [
            "ledger.toml:${budget}"
          ]
          ++ lib.optional cfg.notify "telegram.json:${templates."finance-telegram.json".path}";
          ExecStart = lib.getExe daily;
        };
      };
    })
  ];
}
