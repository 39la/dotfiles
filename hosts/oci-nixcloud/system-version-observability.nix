# NixOS の世代情報を node_exporter の textfile collector へ書き出す。
#
# NixOS/infra の system-version-exporter (node_deployed) と
# prometheus-nixos-exporter (current / booted 世代の registrationTime と
# kernel 一致) を、常駐 exporter を増やさず textfile 1ファイルへ統合したもの。
# 値が取れない項目はその系列だけを落とし、ファイル全体は失敗させない。
# textfile directory の tmpfiles rule は tailnet-observability.nix が所有する。
{
  config,
  lib,
  pkgs,
  ...
}:
let
  textfileDir = "/var/lib/node-exporter/textfile";

  metricsScript = pkgs.writeShellScript "system-version-textfile" ''
    set -u
    umask 0022

    # activation の PATH には jq / grep が含まれないため、依存を固定する。
    PATH="${
      lib.makeBinPath [
        pkgs.coreutils
        pkgs.findutils
        pkgs.gnugrep
        pkgs.jq
        config.nix.package
      ]
    }:$PATH"
    export PATH

    out="${textfileDir}/system-version.prom"
    tmp="$(mktemp "${textfileDir}/.system-version.prom.XXXXXX")"
    trap 'rm -f "$tmp"' EXIT

    : > "$tmp"

    emit() {
      printf '%s\n' "$*" >> "$tmp"
    }

    registration_time() {
      nix path-info --json "$1" 2>/dev/null \
        | jq -r 'if type == "array" then (.[0].registrationTime // empty) else (.[] | .registrationTime // empty) end' \
        | head -n 1
    }

    version_id() {
      grep '^VERSION_ID=' "$1/etc/os-release" 2>/dev/null \
        | head -n 1 \
        | cut -d '=' -f 2- \
        | tr -d '"'
    }

    # node_deployed: 現行世代の profile symlink の mtime を deploy 時刻とする。
    # deploy-rs は activatable wrapper を profile に置くため /run/current-system の
    # 実体とはリンク先が一致しない。system profile の指す世代リンクを正とし、
    # 無ければ infra 方式 (実体へのリンク検索) へ fallback する。
    version="$(cat /run/current-system/nixos-version 2>/dev/null || true)"
    if [ -n "$version" ]; then
      profile=""
      system_link="$(readlink /nix/var/nix/profiles/system || true)"
      if [ -n "$system_link" ]; then
        case "$system_link" in
          /*) profile="$system_link" ;;
          *) profile="/nix/var/nix/profiles/$system_link" ;;
        esac
        if [ ! -L "$profile" ]; then
          profile=""
        fi
      fi
      if [ -z "$profile" ]; then
        drv="$(readlink /run/current-system || true)"
        if [ -n "$drv" ]; then
          profile="$(find /nix/var/nix/profiles -maxdepth 1 -ilname "$drv" | sort | tail -n 1)"
        fi
      fi
      if [ -n "$profile" ]; then
        deployed_date="$(stat -c '%y' "$profile" | cut -c '-16')"
        deployed_seconds="$(stat -c '%Y' "$profile")"
        emit '# HELP node_deployed NixOS system deployment time of the current generation.'
        emit '# TYPE node_deployed gauge'
        emit "node_deployed{version=\"$version\",date=\"$deployed_date\"} $deployed_seconds"
      fi
    fi

    # current / booted 世代が Nix DB へ登録された時刻。
    current_id="$(version_id /run/current-system)"
    current_time="$(registration_time /run/current-system)"
    if [ -n "$current_id" ] && [ -n "$current_time" ]; then
      emit '# HELP nixos_current_system_time_seconds The time the current system generation was registered in the Nix database.'
      emit '# TYPE nixos_current_system_time_seconds gauge'
      emit "nixos_current_system_time_seconds{version_id=\"$current_id\"} $current_time"
    fi

    booted_id="$(version_id /run/booted-system)"
    booted_time="$(registration_time /run/booted-system)"
    if [ -n "$booted_id" ] && [ -n "$booted_time" ]; then
      emit '# HELP nixos_booted_system_time_seconds The time the booted system generation was registered in the Nix database.'
      emit '# TYPE nixos_booted_system_time_seconds gauge'
      emit "nixos_booted_system_time_seconds{version_id=\"$booted_id\"} $booted_time"
    fi

    # booted と current の kernel が一致するか (再起動待ちの検出)。
    current_kernel_link="$(readlink /run/current-system/kernel || true)"
    booted_kernel_link="$(readlink /run/booted-system/kernel || true)"
    if [ -n "$current_kernel_link" ] && [ -n "$booted_kernel_link" ]; then
      emit '# HELP nixos_current_system_kernel_booted Whether the booted kernel matches the one in the current generation.'
      emit '# TYPE nixos_current_system_kernel_booted gauge'
      if [ "$(dirname "$current_kernel_link")" = "$(dirname "$booted_kernel_link")" ]; then
        emit 'nixos_current_system_kernel_booted 1'
      else
        emit 'nixos_current_system_kernel_booted 0'
      fi
    fi

    chmod 0644 "$tmp"
    mv "$tmp" "$out"
    trap - EXIT
  '';
in
{
  # activation 時にも1回書く。以後は timer が定期更新する。
  system.activationScripts.system-version-textfile = ''
    mkdir -pm 0755 ${textfileDir}
    ${metricsScript}
  '';

  systemd.services.system-version-metrics = {
    description = "NixOS の世代情報を node_exporter textfile へ書き出す";
    wantedBy = [ "multi-user.target" ];
    after = [ "nix-daemon.service" ];
    path = [
      pkgs.coreutils
      pkgs.findutils
      pkgs.jq
      config.nix.package
    ];
    serviceConfig = {
      Type = "oneshot";
      ExecStartPre = "${pkgs.coreutils}/bin/mkdir -p ${textfileDir}";
      ExecStart = metricsScript;
      UMask = "0022";
      NoNewPrivileges = true;
      PrivateTmp = true;
      ProtectSystem = "strict";
      ProtectHome = true;
      ReadWritePaths = [ textfileDir ];
    };
  };

  systemd.timers.system-version-metrics = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      Unit = "system-version-metrics.service";
      OnBootSec = "1min";
      OnUnitActiveSec = "5min";
      AccuracySec = "30s";
    };
  };
}
