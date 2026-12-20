# Tor relay (non-exit) と Tor 用 secondary private IP の付与
#
# OCI では reserved public IP が secondary private IP に 1:1 NAT される。
# OS がその private IP を所有しないと inbound が届かないため、tor 起動前に付与する。
# 外向けには public IP を Address として広告し、bind は private IP に対して行う。
#
# 監視は MetricsPort を loopback にだけ bind し、host 側の textfile exporter が
# node_exporter 経由で VictoriaMetrics へ渡す。Onionoo は公開 consensus 側の
# 状態を補完する。ポリシーと運用手順は docs/TOR_MONITORING.md を参照する。
{
  lib,
  pkgs,
  hostVars,
  ...
}:
let
  torPort = 9001;
  # Nyx は cookie 認証の ControlPort、監視は loopback の MetricsPort を使う。
  metricsPort = 9035;
  controlPort = 9051;
  relay = hostVars.tor.relay;
  bridge = hostVars.tor.bridge;
  relayEnabled = relay.privateIp != null && relay.publicIp != null;
  bridgeEnabled = bridge.privateIp != null && bridge.publicIp != null;
  secondaryIps = lib.filter (ip: ip != null) [
    relay.privateIp
    bridge.privateIp
  ];

  textfileDir = "/var/lib/node-exporter/textfile";
  metricsUrl = {
    relay = "http://127.0.0.1:${toString metricsPort}/metrics";
    # webtunnel.nix の MetricsPort と一致させる。
    bridge = "http://127.0.0.1:9036/metrics";
  };

  metricsScript = pkgs.writeShellScript "tor-metrics-textfile" ''
    set -eu
    umask 0022

    out="${textfileDir}/tor.prom"
    tmp="$(mktemp "$(dirname "$out")/.tor.prom.XXXXXX")"
    trap 'rm -f "$tmp"' EXIT
    now="$(date +%s)"

    : > "$tmp"

    ${lib.optionalString relayEnabled ''
      if body="$(curl -fsS --max-time 5 ${metricsUrl.relay})"; then
        printf '%s\n' "$body" >> "$tmp"
        printf 'tor_metrics_up{tor_role="relay"} 1\n' >> "$tmp"
        printf 'tor_metrics_last_success_timestamp_seconds{tor_role="relay"} %s\n' "$now" >> "$tmp"
      else
        printf 'tor_metrics_up{tor_role="relay"} 0\n' >> "$tmp"
      fi
    ''}

    ${lib.optionalString bridgeEnabled ''
      if body="$(curl -fsS --max-time 5 ${metricsUrl.bridge})"; then
        # bridge の series は relay と同じ名前空間なので、全系列を tor_bridge_ へ移す。
        # tor_relay_* は tor_bridge_* に畳み、共通の tor_* (bug counter など) も衝突を避ける。
        printf '%s\n' "$body" \
          | sed \
              -e 's/^# HELP tor_/# HELP tor_bridge_/' \
              -e 's/^# TYPE tor_/# TYPE tor_bridge_/' \
              -e 's/^tor_/tor_bridge_/' \
              -e 's/^# HELP tor_bridge_relay_/# HELP tor_bridge_/' \
              -e 's/^# TYPE tor_bridge_relay_/# TYPE tor_bridge_/' \
              -e 's/^tor_bridge_relay_/tor_bridge_/' \
          >> "$tmp"
        printf 'tor_metrics_up{tor_role="bridge"} 1\n' >> "$tmp"
        printf 'tor_metrics_last_success_timestamp_seconds{tor_role="bridge"} %s\n' "$now" >> "$tmp"
      else
        printf 'tor_metrics_up{tor_role="bridge"} 0\n' >> "$tmp"
      fi
    ''}

    ${lib.optionalString relayEnabled ''
      # MetricsPort にはプロセスメモリが出ないため、tor.service の
      # cgroup メモリと再起動回数を拾う（OOM の前兆検知用）。
      if mem="$(systemctl show tor.service --property=MemoryCurrent --value 2>/dev/null)" && [ "$mem" -gt 0 ] 2>/dev/null; then
        printf 'tor_service_memory_current_bytes{tor_role="relay"} %s\n' "$mem" >> "$tmp"
      fi
      if nr="$(systemctl show tor.service --property=NRestarts --value 2>/dev/null)" && [ "$nr" -ge 0 ] 2>/dev/null; then
        printf 'tor_service_restarts{tor_role="relay"} %s\n' "$nr" >> "$tmp"
      fi
    ''}

    ${lib.optionalString bridgeEnabled ''
      if mem="$(systemctl show tor-webtunnel.service --property=MemoryCurrent --value 2>/dev/null)" && [ "$mem" -gt 0 ] 2>/dev/null; then
        printf 'tor_service_memory_current_bytes{tor_role="bridge"} %s\n' "$mem" >> "$tmp"
      fi
      if nr="$(systemctl show tor-webtunnel.service --property=NRestarts --value 2>/dev/null)" && [ "$nr" -ge 0 ] 2>/dev/null; then
        printf 'tor_service_restarts{tor_role="bridge"} %s\n' "$nr" >> "$tmp"
      fi
    ''}

    chmod 0644 "$tmp"
    mv "$tmp" "$out"
    trap - EXIT
  '';

  relayOnionooFilter = pkgs.writeText "tor-onionoo-relay.jq" ''
    .relays[0] as $r
    | "tor_onionoo_running{tor_role=\"\($role)\"} \(if ($r.running // false) then 1 else 0 end)",
      "tor_onionoo_hibernating{tor_role=\"\($role)\"} \(if ($r.hibernating // false) then 1 else 0 end)",
      "tor_onionoo_measured{tor_role=\"\($role)\"} \(if ($r.measured // false) then 1 else 0 end)",
      (if ($r | has("recommended_version")) then "tor_onionoo_recommended_version{tor_role=\"\($role)\"} \(if $r.recommended_version then 1 else 0 end)" else empty end),
      "tor_onionoo_consensus_weight{tor_role=\"\($role)\"} \($r.consensus_weight // 0)",
      "tor_onionoo_guard_probability{tor_role=\"\($role)\"} \($r.guard_probability // 0)",
      "tor_onionoo_middle_probability{tor_role=\"\($role)\"} \($r.middle_probability // 0)",
      "tor_onionoo_exit_probability{tor_role=\"\($role)\"} \($r.exit_probability // 0)",
      "tor_onionoo_observed_bandwidth_bytes{tor_role=\"\($role)\"} \($r.observed_bandwidth // 0)",
      "tor_onionoo_advertised_bandwidth_bytes{tor_role=\"\($role)\"} \($r.advertised_bandwidth // 0)",
      "tor_onionoo_overload_general_timestamp{tor_role=\"\($role)\"} \($r.overload_general_timestamp // 0)",
      "tor_onionoo_last_seen_timestamp{tor_role=\"\($role)\"} \(try (($r.last_seen // "") | sub(" "; "T") + "Z" | fromdateiso8601) catch 0)",
      "tor_onionoo_version_status{tor_role=\"\($role)\",status=\"\($r.version_status // "unknown")\"} 1",
      (
        ["Fast", "Guard", "Stable", "Running", "Exit", "HSDir", "V2Dir", "Sybil", "Authority"][]
        as $flag
        | "tor_onionoo_flag{tor_role=\"\($role)\",flag=\"\($flag)\"} \(if (($r.flags // []) | index($flag)) then 1 else 0 end)"
      )
  '';

  bridgeOnionooFilter = pkgs.writeText "tor-onionoo-bridge.jq" ''
    .bridges[0] as $r
    | "tor_onionoo_running{tor_role=\"\($role)\"} \(if ($r.running // false) then 1 else 0 end)",
      (if ($r | has("recommended_version")) then "tor_onionoo_recommended_version{tor_role=\"\($role)\"} \(if $r.recommended_version then 1 else 0 end)" else empty end),
      "tor_onionoo_advertised_bandwidth_bytes{tor_role=\"\($role)\"} \($r.advertised_bandwidth // 0)",
      "tor_onionoo_overload_general_timestamp{tor_role=\"\($role)\"} \($r.overload_general_timestamp // 0)",
      "tor_onionoo_last_seen_timestamp{tor_role=\"\($role)\"} \(try (($r.last_seen // "") | sub(" "; "T") + "Z" | fromdateiso8601) catch 0)",
      "tor_onionoo_bridgedb_distributor{tor_role=\"\($role)\",distributor=\"\($r.bridgedb_distributor // "unknown")\"} 1",
      (
        ["Fast", "Running", "Stable"][]
        as $flag
        | "tor_onionoo_flag{tor_role=\"\($role)\",flag=\"\($flag)\"} \(if (($r.flags // []) | index($flag)) then 1 else 0 end)"
      )
  '';

  onionooScript = pkgs.writeShellScript "tor-onionoo-textfile" ''
    set -eu
    umask 0022

    out="${textfileDir}/onionoo.prom"
    tmp="$(mktemp "$(dirname "$out")/.onionoo.prom.XXXXXX")"
    trap 'rm -f "$tmp"' EXIT
    state="''${STATE_DIRECTORY:?STATE_DIRECTORY is required}"
    now="$(date +%s)"

    : > "$tmp"

    # Onionoo は gzip と If-Modified-Since によるキャッシュを要求する。
    # 200 のときだけ cache を置き換え、304 は既存 cache を使う。
    fetch() {
      name="$1"
      url="$2"
      cache="$state/$name.json"
      body="$state/$name.json.tmp"

      if [ -s "$cache" ]; then
        code="$(curl -sS --compressed --max-time 20 --remote-time -z "$cache" -o "$body" -w '%{http_code}' "$url" || true)"
      else
        code="$(curl -sS --compressed --max-time 20 -o "$body" -w '%{http_code}' "$url" || true)"
      fi

      case "$code" in
        200)
          mv "$body" "$cache"
          ;;
        304)
          rm -f "$body"
          ;;
        *)
          rm -f "$body"
          return 1
          ;;
      esac
    }

    ${lib.optionalString relayEnabled ''
      if [ -r /var/lib/tor/fingerprint ]; then
        relay_fp="$(cut -d' ' -f2 /var/lib/tor/fingerprint)"
        relay_cache="relay-$relay_fp"
        if fetch "$relay_cache" "https://onionoo.torproject.org/details?type=relay&lookup=$relay_fp" \
          && jq -e '.relays[0]' "$state/$relay_cache.json" > /dev/null 2>&1; then
          jq -r --arg role relay -f ${relayOnionooFilter} "$state/$relay_cache.json" >> "$tmp"
          printf 'tor_onionoo_up{tor_role="relay"} 1\n' >> "$tmp"
          printf 'tor_onionoo_last_success_timestamp_seconds{tor_role="relay"} %s\n' "$now" >> "$tmp"
        else
          printf 'tor_onionoo_up{tor_role="relay"} 0\n' >> "$tmp"
        fi
      else
        printf 'tor_onionoo_up{tor_role="relay"} 0\n' >> "$tmp"
      fi
    ''}

    ${lib.optionalString bridgeEnabled ''
      if [ -r /var/lib/tor-webtunnel/hashed-fingerprint ]; then
        # bridge の fingerprint は URL に出さず、Tor が DataDirectory に書く
        # hashed-fingerprint を使う (Onionoo の lookup と同じ値)。
        bridge_hash="$(cut -d' ' -f2 /var/lib/tor-webtunnel/hashed-fingerprint)"
        bridge_cache="bridge-$bridge_hash"
        if fetch "$bridge_cache" "https://onionoo.torproject.org/details?type=bridge&lookup=$bridge_hash" \
          && jq -e '.bridges[0]' "$state/$bridge_cache.json" > /dev/null 2>&1; then
          jq -r --arg role bridge -f ${bridgeOnionooFilter} "$state/$bridge_cache.json" >> "$tmp"
          printf 'tor_onionoo_up{tor_role="bridge"} 1\n' >> "$tmp"
          printf 'tor_onionoo_last_success_timestamp_seconds{tor_role="bridge"} %s\n' "$now" >> "$tmp"
        else
          printf 'tor_onionoo_up{tor_role="bridge"} 0\n' >> "$tmp"
        fi
      else
        printf 'tor_onionoo_up{tor_role="bridge"} 0\n' >> "$tmp"
      fi
    ''}

    chmod 0644 "$tmp"
    mv "$tmp" "$out"
    trap - EXIT
  '';
in
{
  # Terraform で private/public IP が揃うまで各 Tor node は構成しない。
  systemd = {
    tmpfiles.rules = lib.mkIf (relayEnabled || bridgeEnabled) [
      "d ${textfileDir} 0755 root root -"
    ];

    services = {
      tor-secondary-ips = lib.mkIf (secondaryIps != [ ]) {
        description = "OCI Tor 用 secondary private IP を付与";
        wantedBy = [ "multi-user.target" ];
        wants = [ "network-online.target" ];
        after = [ "network-online.target" ];
        path = with pkgs; [
          coreutils
          iproute2
        ];
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
        };
        script = ''
          # Phase 4 Step 2: Tor の IP は public VNIC 上にある。
          iface=${lib.escapeShellArg hostVars.public.interface}
          ${lib.concatMapStringsSep "\n" (
            ip: "ip addr replace ${lib.escapeShellArg ip}/24 dev \"$iface\" noprefixroute"
          ) secondaryIps}
        '';
      };

      tor = lib.mkIf relayEnabled {
        after = [ "tor-secondary-ips.service" ];
        requires = [ "tor-secondary-ips.service" ];
        # torrc の変更は再起動ではなく HUP reload で反映する。プロセスが
        # 継続するため uptime (HSDir / Guard の前提) がリセットされない。
        # ORPort や bind アドレスなど reload で反映できない変更は、別途
        # タイミングを選んで明示的に再起動する。
        reloadIfChanged = true;
        # メモリ暴走時の受け皿（2026-12-02 OOM の教訓）。暴走しても
        # ホスト全体を巻き込まず、tor が自 cgroup 内で落ちて再起動する。
        # 2026-12-03 に live へも set-property で同値を適用済み。
        serviceConfig = {
          MemoryHigh = "6G";
          MemoryMax = "8G";
          MemorySwapMax = "0";
        };
      };

      tor-metrics = lib.mkIf (relayEnabled || bridgeEnabled) {
        description = "Tor MetricsPort を node_exporter textfile へ書き出す";
        wantedBy = [ "multi-user.target" ];
        after = [
          "tor.service"
          "tor-webtunnel.service"
        ];
        path = with pkgs; [
          coreutils
          curl
          gnused
          systemd
        ];
        serviceConfig = {
          Type = "oneshot";
          ExecStart = metricsScript;
          UMask = "0022";
          NoNewPrivileges = true;
          PrivateTmp = true;
          ProtectSystem = "strict";
          ProtectHome = true;
          ReadWritePaths = [ textfileDir ];
        };
      };

      tor-onionoo = lib.mkIf (relayEnabled || bridgeEnabled) {
        description = "Tor の Onionoo 情報を node_exporter textfile へ書き出す";
        wantedBy = [ "multi-user.target" ];
        wants = [ "network-online.target" ];
        after = [
          "network-online.target"
          "tor.service"
          "tor-webtunnel.service"
        ];
        path = with pkgs; [
          coreutils
          curl
          jq
        ];
        serviceConfig = {
          Type = "oneshot";
          ExecStart = onionooScript;
          StateDirectory = "tor-onionoo";
          StateDirectoryMode = "0700";
          UMask = "0022";
          NoNewPrivileges = true;
          PrivateTmp = true;
          ProtectSystem = "strict";
          ProtectHome = true;
          ReadWritePaths = [ textfileDir ];
        };
      };
    };

    timers = lib.mkIf (relayEnabled || bridgeEnabled) {
      tor-metrics = {
        wantedBy = [ "timers.target" ];
        timerConfig = {
          Unit = "tor-metrics.service";
          OnBootSec = "1min";
          OnUnitActiveSec = "30s";
          AccuracySec = "5s";
        };
      };

      tor-onionoo = {
        wantedBy = [ "timers.target" ];
        timerConfig = {
          Unit = "tor-onionoo.service";
          OnBootSec = "2min";
          OnUnitActiveSec = "15min";
          AccuracySec = "1min";
        };
      };
    };
  };

  services.tor = lib.mkIf relayEnabled {
    enable = true;
    openFirewall = true;
    relay = {
      enable = true;
      role = "relay";
    };
    settings = {
      Nickname = relay.nickname;
      ContactInfo = relay.contactInfo;
      Address = relay.publicIp;
      OutboundBindAddress = relay.privateIp;
      ORPort = [
        {
          addr = relay.privateIp;
          port = torPort;
        }
      ];
      ExitRelay = false;
      RelayBandwidthRate = "5 MBytes";
      RelayBandwidthBurst = "10 MBytes";
      MaxMemInQueues = "2048 MB";
      MaxOnionQueueDelay = "500 msec";
      AccountingMax = "6 TBytes";
      AccountingRule = "in";
      AccountingStart = "month 1 00:00";
      MetricsPort = "127.0.0.1:${toString metricsPort}";
      MetricsPortPolicy = "accept 127.0.0.1";
      ControlPort = [
        {
          addr = "127.0.0.1";
          port = controlPort;
        }
      ];
      CookieAuthentication = true;
    };
  };

  # 対話調査は Nyx、常時監視は VictoriaMetrics/Grafana が担う。
  environment.systemPackages = lib.optional relayEnabled pkgs.nyx;
}
