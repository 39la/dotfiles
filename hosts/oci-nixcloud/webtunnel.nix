# Tor WebTunnel bridge (non-exit)
#
# relay とは別の Tor instance として動かす。WebTunnel plugin は loopback で
# 待ち受け、Caddy が bridge 用 public IP の 443 で TLS を終端して secret path
# だけを plugin へ転送する。
{
  lib,
  pkgs,
  hostVars,
  ...
}:
let
  bridge = hostVars.tor.bridge;
  bridgeEnabled = bridge.privateIp != null && bridge.publicIp != null;
  # relay 側 (9035) と衝突させない。取得は host の textfile exporter のみ。
  metricsPort = 9036;
  # WEBTUNNEL_PATH はホストローカル永続化 (repo 外)。値は bridge の秘密パス。
  webtunnelEnvFile = "/persist/var/lib/webtunnel/env";
  torrc = pkgs.writeShellScript "tor-webtunnel-config" ''
    umask 077
    {
      echo "BridgeRelay 1"
      echo "ORPort 127.0.0.1:auto"
      echo "AssumeReachable 1"
      echo "ServerTransportPlugin webtunnel exec ${lib.getExe' pkgs.webtunnel "server"}"
      echo "ServerTransportListenAddr webtunnel 127.0.0.1:15000"
      echo "ServerTransportOptions webtunnel url=https://${bridge.domain}/$WEBTUNNEL_PATH"
      echo "ExtORPort auto"
      echo "OutboundBindAddress ${bridge.privateIp}"
      echo "GeoIPFile ${pkgs.tor.geoip}/share/tor/geoip"
      echo "GeoIPv6File ${pkgs.tor.geoip}/share/tor/geoip6"
      echo "ContactInfo ${bridge.contactInfo}"
      echo "Nickname ${bridge.nickname}"
      echo "SocksPort 0"
      echo "MetricsPort 127.0.0.1:${toString metricsPort}"
      echo "MetricsPortPolicy accept 127.0.0.1"
      echo "DataDirectory /var/lib/tor-webtunnel"
      echo "RelayBandwidthRate 2 MBytes"
      echo "RelayBandwidthBurst 4 MBytes"
      echo "AccountingMax 2 TBytes"
      echo "AccountingRule sum"
      echo "AccountingStart month 1 00:00"
    } > /run/tor-webtunnel/torrc
  '';
  # reload 時は torrc を再生成してから本体へ HUP を送る (ExecStartPre は
  # 起動時にしか走らないため、reload 側でも生成をやり直す必要がある)。
  reloadScript = pkgs.writeShellScript "tor-webtunnel-reload" ''
    set -eu
    ${torrc}
    exec ${pkgs.coreutils}/bin/kill -HUP "$1"
  '';
in
{
  users = lib.mkIf bridgeEnabled {
    groups.tor-webtunnel = { };
    users.tor-webtunnel = {
      isSystemUser = true;
      group = "tor-webtunnel";
    };
  };

  services.caddy = lib.mkIf bridgeEnabled {
    enable = true;
    email = bridge.acmeEmail;
    openFirewall = true;
    environmentFile = webtunnelEnvFile;
    virtualHosts."${bridge.domain}" = {
      listenAddresses = [ bridge.privateIp ];
      extraConfig = ''
        tracing {
          span webtunnel
        }
        @webtunnel path /{$WEBTUNNEL_PATH}
        handle @webtunnel {
          reverse_proxy 127.0.0.1:15000
        }
        handle {
          respond "Not Found" 404
        }
      '';
    };
  };

  systemd.services = lib.mkIf bridgeEnabled {
    caddy = {
      after = [ "tor-secondary-ips.service" ];
      requires = [ "tor-secondary-ips.service" ];
      # Observability expansion #2: Caddy native OTel tracing.
      # Exporter is configured via OTel env conventions. Caddy's exporter
      # speaks OTLP/HTTP, so it must target Alloy's HTTP receiver on the
      # host loopback (127.0.0.1:4318) - the gRPC port 4317 answers with
      # HTTP/2 frames and the export fails with a malformed-response error.
      serviceConfig.Environment = [
        "OTEL_EXPORTER_OTLP_ENDPOINT=http://127.0.0.1:4318"
        "OTEL_SERVICE_NAME=caddy"
      ];
    };

    tor-webtunnel = {
      description = "Tor WebTunnel bridge";
      # torrc の変更は再起動ではなく reload で反映する (relay 側と同じ方針)。
      reloadIfChanged = true;
      wantedBy = [ "multi-user.target" ];
      wants = [ "network-online.target" ];
      after = [
        "network-online.target"
        "tor-secondary-ips.service"
      ];
      requires = [ "tor-secondary-ips.service" ];
      serviceConfig = {
        EnvironmentFile = webtunnelEnvFile;
        User = "tor-webtunnel";
        Group = "tor-webtunnel";
        StateDirectory = "tor-webtunnel";
        StateDirectoryMode = "0700";
        RuntimeDirectory = "tor-webtunnel";
        RuntimeDirectoryMode = "0700";
        Type = "simple";
        ExecStartPre = torrc;
        ExecReload = "${reloadScript} $MAINPID";
        ExecStart = "${pkgs.tor}/bin/tor -f /run/tor-webtunnel/torrc";
        Restart = "on-failure";
        RestartSec = 10;
        UMask = "0077";
        NoNewPrivileges = true;
        PrivateTmp = true;
      };
    };
  };
}
