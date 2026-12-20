# Tailnet の観測用 textfile exporter。
#
# node_exporter の textfile collector へ status / netcheck / service probe を書き、
# 既存の VictoriaMetrics → Grafana 経路に載せる。新しい listener は増やさない。
# 設計と運用手順は docs/TAILNET_OBSERVABILITY.md を参照する。
{ pkgs, ... }:
let
  textfileDir = "/var/lib/node-exporter/textfile";

  metricsScript = pkgs.writeShellScript "tailscale-metrics-textfile" ''
    set -euo pipefail
    umask 0022

    out="${textfileDir}/tailscale.prom"
    tmp="$(mktemp "${textfileDir}/.tailscale.prom.XXXXXX")"
    trap 'rm -f "$tmp"' EXIT
    now="$(date +%s)"

    : > "$tmp"

    emit_type() {
      printf '# TYPE %s %s\n' "$1" "$2" >> "$tmp"
    }
    emit() {
      printf '%s\n' "$*" >> "$tmp"
    }

    emit_type tailscale_compose_tailnet_active gauge
    if systemctl is-active --quiet compose-tailnet.service; then
      emit "tailscale_compose_tailnet_active 1"
    else
      emit "tailscale_compose_tailnet_active 0"
    fi

    emit_type tailscale_daemon_up gauge
    emit_type tailscale_self_online gauge
    emit_type tailscale_health_ok gauge
    emit_type tailscale_health_issue gauge
    emit_type tailscale_self_key_expiry_seconds gauge
    emit_type tailscale_self_tag gauge
    emit_type tailscale_peer_online gauge
    emit_type tailscale_peer_last_seen_seconds gauge
    emit_type tailscale_peer_key_expiry_seconds gauge
    emit_type tailscale_peer_path gauge
    emit_type tailscale_peer_relay gauge
    emit_type tailscale_peer_tag gauge
    emit_type tailscale_peer_route_advertised gauge
    emit_type tailscale_accept_routes gauge
    emit_type tailscale_advertise_exit_node gauge
    emit_type tailscale_advertised_route gauge
    emit_type tailscale_build_info gauge
    emit_type tailscale_metrics_up gauge
    emit_type tailscale_metrics_last_success_timestamp_seconds gauge
    emit_type tailscale_netmap_peers gauge
    emit_type tailscale_derp_connections gauge
    emit_type tailscale_wireguard_established gauge
    emit_type tailscale_wireguard_handshake gauge
    emit_type tailscale_ssh_sessions gauge
    emit_type tailscale_map_requests_active gauge
    emit_type tailscale_udprelay_open gauge
    emit_type tailscale_udp_rxq_overflows_total counter

    if status="$(tailscale status --json 2>/dev/null)"; then
      emit "tailscale_daemon_up 1"

      version="$(tailscale version 2>/dev/null | head -n1 || true)"
      if [ -n "$version" ]; then
        emit "tailscale_build_info{version=\"$version\"} 1"
      fi

      jq -r '
        "tailscale_self_online \(if (.Self.Online // false) then 1 else 0 end)",
        "tailscale_health_ok \(if ((.Health // []) | length) == 0 then 1 else 0 end)",
        ((.Health // [])[] | "tailscale_health_issue{issue=\"\(tojson | .[1:-1])\"} 1"),
        (if ((.Self.KeyExpiry // "") == "") or (((.Self.KeyExpiry // "") | startswith("0001-"))) then empty else
          "tailscale_self_key_expiry_seconds \(.Self.KeyExpiry | sub("\\.[0-9]+Z$"; "Z") | fromdateiso8601)"
        end),
        ((.Self.Tags // [])[] | "tailscale_self_tag{tag=\"\(.)\"} 1")
      ' <<<"$status" >> "$tmp"

      jq -r --argjson now "$now" '
        .Peer[]? as $p |
        ($p.DNSName // $p.HostName // "unknown" | sub("\\.$"; "") | split(".")[0]) as $n |
        "tailscale_peer_online{peer=\"\($n)\"} \(if ($p.Online // false) then 1 else 0 end)",
        (if ($p.Online // false) then empty else
          (($p.LastSeen // "") | if . == "" or startswith("0001-") then empty else
            (sub("\\.[0-9]+Z$"; "Z") | fromdateiso8601) as $seen
            | "tailscale_peer_last_seen_seconds{peer=\"\($n)\"} \($now - $seen)"
          end)
        end),
        (if (($p.KeyExpiry // "") == "") or (((($p.KeyExpiry // "") | startswith("0001-")))) then empty else
          "tailscale_peer_key_expiry_seconds{peer=\"\($n)\"} \($p.KeyExpiry | sub("\\.[0-9]+Z$"; "Z") | fromdateiso8601)"
        end),
        "tailscale_peer_path{peer=\"\($n)\",path=\"\(if ($p.Online // false) then (if ($p.CurAddr // "") != "" then "direct" elif ($p.Relay // "") != "" then "derp" else "unknown" end) else "offline" end)\"} 1",
        (if ($p.Relay // "") != "" then "tailscale_peer_relay{peer=\"\($n)\",region=\"\($p.Relay)\"} 1" else empty end),
        (($p.Tags // [])[] | "tailscale_peer_tag{peer=\"\($n)\",tag=\"\(.)\"} 1"),
        (($p.PrimaryRoutes // [])[] | "tailscale_peer_route_advertised{peer=\"\($n)\",cidr=\"\(.)\"} 1")
      ' <<<"$status" >> "$tmp"
    else
      emit "tailscale_daemon_up 0"
    fi

    if prefs="$(tailscale debug prefs 2>/dev/null)"; then
      jq -r '
        "tailscale_accept_routes \(if (.RouteAll // false) then 1 else 0 end)",
        "tailscale_advertise_exit_node \(if (.AdvertiseExitNode // false) then 1 else 0 end)",
        ((.AdvertiseRoutes // [])[] | "tailscale_advertised_route{cidr=\"\(.)\"} 1")
      ' <<<"$prefs" >> "$tmp"
    fi

    if metrics="$(tailscale debug metrics 2>/dev/null)"; then
      emit "tailscale_metrics_up 1"
      emit "tailscale_metrics_last_success_timestamp_seconds $now"

      value() {
        printf '%s\n' "$metrics" | grep -m1 "^$1 " | cut -d' ' -f2 || true
      }

      for pair in \
        "tailscale_netmap_peers magicsock_netmap_num_peers" \
        "tailscale_derp_connections magicsock_num_derp_conns" \
        "tailscale_wireguard_established localbackend_peer_wireguard_state_established" \
        "tailscale_wireguard_handshake localbackend_peer_wireguard_state_handshake" \
        "tailscale_ssh_sessions ssh_active_sessions" \
        "tailscale_map_requests_active controlclient_map_requests_active" \
        "tailscale_udprelay_open udprelay_endpoints_open" \
        "tailscale_udp_rxq_overflows_total magicsock_udp_rxq_overflows"; do
        set -- $pair
        metric_value="$(value "$2")"
        if [ -n "$metric_value" ]; then
          emit "$1 $metric_value"
        fi
      done
    else
      emit "tailscale_metrics_up 0"
    fi

    chmod 0644 "$tmp"
    mv "$tmp" "$out"
    trap - EXIT
  '';

  netcheckScript = pkgs.writeShellScript "tailscale-netcheck-textfile" ''
    set -euo pipefail
    umask 0022

    out="${textfileDir}/tailscale-netcheck.prom"
    tmp="$(mktemp "${textfileDir}/.tailscale-netcheck.prom.XXXXXX")"
    trap 'rm -f "$tmp"' EXIT
    now="$(date +%s)"

    : > "$tmp"

    emit_type() {
      printf '# TYPE %s %s\n' "$1" "$2" >> "$tmp"
    }
    emit() {
      printf '%s\n' "$*" >> "$tmp"
    }

    emit_type tailscale_netcheck_up gauge
    emit_type tailscale_netcheck_udp_ok gauge
    emit_type tailscale_netcheck_ipv4_ok gauge
    emit_type tailscale_netcheck_ipv6_ok gauge
    emit_type tailscale_netcheck_mapping_varies gauge
    emit_type tailscale_netcheck_preferred_derp gauge
    emit_type tailscale_netcheck_success_timestamp_seconds gauge

    if report="$(tailscale netcheck --format=json 2>/dev/null)"; then
      emit "tailscale_netcheck_up 1"
      emit "tailscale_netcheck_success_timestamp_seconds $now"
      jq -r '
        "tailscale_netcheck_udp_ok \(if (.UDP // false) then 1 else 0 end)",
        "tailscale_netcheck_ipv4_ok \(if (.IPv4 // false) then 1 else 0 end)",
        "tailscale_netcheck_ipv6_ok \(if (.IPv6 // false) then 1 else 0 end)",
        "tailscale_netcheck_mapping_varies \(if (.MappingVariesByDestIP // false) then 1 else 0 end)",
        (if .PreferredDERP != null then "tailscale_netcheck_preferred_derp{region=\"\(.PreferredDERP)\"} 1" else empty end)
      ' <<<"$report" >> "$tmp"
    else
      emit "tailscale_netcheck_up 0"
    fi

    chmod 0644 "$tmp"
    mv "$tmp" "$out"
    trap - EXIT
  '';

  probeScript = pkgs.writeShellScript "tailscale-probe-textfile" ''
    set -euo pipefail
    umask 0022

    out="${textfileDir}/tailscale-probe.prom"
    tmp="$(mktemp "${textfileDir}/.tailscale-probe.prom.XXXXXX")"
    trap 'rm -f "$tmp"' EXIT
    now="$(date +%s)"

    : > "$tmp"

    emit_type() {
      printf '# TYPE %s %s\n' "$1" "$2" >> "$tmp"
    }
    emit() {
      printf '%s\n' "$*" >> "$tmp"
    }

    emit_type tailscale_probe_up gauge
    emit_type tailscale_probe_last_success_timestamp_seconds gauge
    emit_type tailscale_serve_service gauge
    emit_type tailscale_serve_target gauge
    emit_type tailscale_service_resolvable gauge
    emit_type tailscale_service_probe_success gauge
    emit_type tailscale_service_probe_http_status gauge
    emit_type tailscale_service_probe_duration_seconds gauge

    if status="$(tailscale status --json 2>/dev/null)" && serve="$(tailscale serve status --json 2>/dev/null)"; then
      suffix="$(jq -r '.MagicDNSSuffix // ""' <<<"$status")"
      if [ -z "$suffix" ]; then
        emit "tailscale_probe_up 0"
      else
        emit "tailscale_probe_up 1"
        emit "tailscale_probe_last_success_timestamp_seconds $now"

        while IFS= read -r service; do
          [ -n "$service" ] || continue
          name="''${service#svc:}"
          host="$name.$suffix"
          target="$(jq -r --arg s "$service" '(.Services[$s].Web // {}) | to_entries[0].value.Handlers["/"].Proxy // empty' <<<"$serve")"

          emit "tailscale_serve_service{service=\"$service\"} 1"
          if [ -n "$target" ]; then
            emit "tailscale_serve_target{service=\"$service\",target=\"$target\"} 1"
          fi

          if getent ahosts "$host" >/dev/null 2>&1; then
            resolvable=1
          else
            resolvable=0
          fi
          emit "tailscale_service_resolvable{service=\"$service\"} $resolvable"

          if [ "$resolvable" -eq 1 ]; then
            result="$(curl -sS -o /dev/null -w '%{http_code} %{time_total}' --max-time 5 "https://$host/" 2>/dev/null || true)"
            code="''${result%% *}"
            duration="''${result#* }"
            [ -n "$code" ] || code=000
            [ -n "$duration" ] || duration=0

            if [ "$code" != "000" ] && [ "$code" -ge 100 ] 2>/dev/null && [ "$code" -lt 500 ] 2>/dev/null; then
              success=1
            else
              success=0
            fi

            emit "tailscale_service_probe_success{service=\"$service\"} $success"
            emit "tailscale_service_probe_http_status{service=\"$service\"} $code"
            emit "tailscale_service_probe_duration_seconds{service=\"$service\"} $duration"
          else
            emit "tailscale_service_probe_success{service=\"$service\"} 0"
            emit "tailscale_service_probe_http_status{service=\"$service\"} 000"
          fi
        done < <(jq -r '(.Services // {}) | keys[]' <<<"$serve")
      fi
    else
      emit "tailscale_probe_up 0"
    fi

    chmod 0644 "$tmp"
    mv "$tmp" "$out"
    trap - EXIT
  '';

  failedUnitsScript = pkgs.writeShellScript "systemd-failed-units-textfile" ''
    set -u
    umask 0022

    out="${textfileDir}/systemd-failed.prom"
    tmp="$(mktemp "${textfileDir}/.systemd-failed.prom.XXXXXX")"
    trap 'rm -f "$tmp"' EXIT

    count="$(systemctl list-units --state=failed --no-legend --no-pager 2>/dev/null | wc -l | tr -d ' ')"

    {
      printf '# HELP systemd_failed_unit_count Number of systemd units in a failed state.\n'
      printf '# TYPE systemd_failed_unit_count gauge\n'
      printf 'systemd_failed_unit_count %s\n' "$count"
    } > "$tmp"

    chmod 0644 "$tmp"
    mv "$tmp" "$out"
    trap - EXIT
  '';

  mkExporterService =
    {
      description,
      script,
      after ? [ ],
      extraPath ? [ ],
      environment ? { },
    }:
    {
      inherit description after environment;
      wantedBy = [ "multi-user.target" ];
      path = [
        pkgs.coreutils
        pkgs.jq
        pkgs.tailscale
      ]
      ++ extraPath;
      serviceConfig = {
        Type = "oneshot";
        ExecStartPre = "${pkgs.coreutils}/bin/mkdir -p ${textfileDir}";
        ExecStart = script;
        UMask = "0022";
        NoNewPrivileges = true;
        PrivateTmp = true;
        ProtectSystem = "strict";
        ProtectHome = true;
        ReadWritePaths = [ textfileDir ];
      };
    };
in
{
  # node_exporter の textfile collector と共有する。observability stack の
  # deploy 前でも timer が失敗しないよう、Nix 側でもディレクトリを用意する。
  systemd = {
    tmpfiles.rules = [
      "d ${textfileDir} 0755 root root -"
    ];

    services = {
      tailscale-metrics = mkExporterService {
        description = "Tailscale status と debug metrics を node_exporter textfile へ書き出す";
        script = metricsScript;
        after = [ "tailscaled.service" ];
        extraPath = with pkgs; [
          gnugrep
          systemd
        ];
      };

      tailscale-netcheck = mkExporterService {
        description = "Tailscale netcheck を node_exporter textfile へ書き出す";
        script = netcheckScript;
        after = [ "tailscaled.service" ];
      };

      systemd-failed-units = mkExporterService {
        description = "systemd の failed unit 数を node_exporter textfile へ書き出す";
        script = failedUnitsScript;
        extraPath = with pkgs; [
          systemd
        ];
      };

      tailscale-probe = mkExporterService {
        description = "Tailscale Service の DNS / HTTPS 到達性を node_exporter textfile へ書き出す";
        script = probeScript;
        after = [
          "tailscaled.service"
          "compose-tailnet.service"
        ];
        extraPath = with pkgs; [
          curl
          glibc.bin
        ];
        environment.SSL_CERT_FILE = "${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt";
      };
    };

    timers = {
      tailscale-metrics = {
        wantedBy = [ "timers.target" ];
        timerConfig = {
          Unit = "tailscale-metrics.service";
          OnBootSec = "1min";
          OnUnitActiveSec = "30s";
          AccuracySec = "5s";
        };
      };

      systemd-failed-units = {
        wantedBy = [ "timers.target" ];
        timerConfig = {
          Unit = "systemd-failed-units.service";
          OnBootSec = "1min";
          OnUnitActiveSec = "5min";
          AccuracySec = "30s";
        };
      };

      tailscale-netcheck = {
        wantedBy = [ "timers.target" ];
        timerConfig = {
          Unit = "tailscale-netcheck.service";
          OnBootSec = "2min";
          OnUnitActiveSec = "15min";
          AccuracySec = "1min";
        };
      };

      tailscale-probe = {
        wantedBy = [ "timers.target" ];
        timerConfig = {
          Unit = "tailscale-probe.service";
          OnBootSec = "2min";
          OnUnitActiveSec = "60s";
          AccuracySec = "10s";
        };
      };
    };
  };
}
