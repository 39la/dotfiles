{
  hostVars,
  lib,
  pkgs,
  ...
}:
let
  network = hostVars.networking;
  tailscaleSetFlags = [
    "--accept-routes=${lib.boolToString network.acceptRoutes}"
    "--advertise-exit-node=${lib.boolToString network.advertiseExitNode}"
    "--advertise-routes=${lib.concatStringsSep "," network.subnets}"
    "--ssh=true"
  ];
  hostnameFlag = lib.optional (network.hostname != null) "--hostname=${network.hostname}";
  pool = builtins.fromJSON (builtins.readFile ./crawler-egress.json);
  privateIps = map (entry: entry.private_ip) pool;
  globalpingPrivateIp = hostVars.globalping.privateIp;
  # Warrior subnet の egress は crawler プール #1 へ SNAT する。
  warriorSubnet = network.dockerSubnets.warrior;
  warriorEgressIp = (builtins.head pool).private_ip;
  globalpingEnabled = globalpingPrivateIp != null;
  globalpingSubnet = network.dockerSubnets.globalping;
  mkSecondaryIpService =
    {
      description,
      ips,
      before ? [ ],
      # 付与先 iface を固定する場合に指定する (VNIC 分割後の egress 等)。
      # null の間は従来通り default route の iface を自動検出する。
      iface ? null,
    }:
    {
      inherit description before;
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
        ${
          if iface != null then
            "iface=${lib.escapeShellArg iface}"
          else
            ''
              iface="$(ip -o -4 route show to default | cut -d' ' -f5 | head -n1)"
              if [ -z "$iface" ]; then
                echo "default route interface not found" >&2
                exit 1
              fi
            ''
        }
        ${lib.concatMapStringsSep "\n" (
          ip: "ip addr replace ${lib.escapeShellArg ip}/24 dev \"$iface\" noprefixroute"
        ) ips}
      '';
    };
in
{
  networking = {
    firewall = {
      trustedInterfaces = [ "tailscale0" ];
      checkReversePath = "loose";
      # Hermesコンテナからcrawler egress proxyへ到達するための経路。
      # Globalping probeコンテナのegressは専用secondary private IPへSNATする。
      extraCommands = lib.concatStringsSep "\n" (
        [
          "iptables -w -A nixos-fw -s ${network.dockerSubnets.hermes} -p tcp --dport 19001:19020 -j nixos-fw-accept"
        ]
        ++ lib.optionals globalpingEnabled [
          "iptables -w -t nat -C POSTROUTING -s ${globalpingSubnet} ! -d ${globalpingSubnet} -j SNAT --to-source ${globalpingPrivateIp} 2>/dev/null || iptables -w -t nat -I POSTROUTING 1 -s ${globalpingSubnet} ! -d ${globalpingSubnet} -j SNAT --to-source ${globalpingPrivateIp}"
        ]
        ++ [
          "iptables -w -t nat -C POSTROUTING -s ${warriorSubnet} ! -d ${warriorSubnet} -j SNAT --to-source ${warriorEgressIp} 2>/dev/null || iptables -w -t nat -I POSTROUTING 1 -s ${warriorSubnet} ! -d ${warriorSubnet} -j SNAT --to-source ${warriorEgressIp}"
        ]
      );
      extraStopCommands = lib.concatStringsSep "\n" (
        lib.optional globalpingEnabled "iptables -w -t nat -D POSTROUTING -s ${globalpingSubnet} ! -d ${globalpingSubnet} -j SNAT --to-source ${globalpingPrivateIp} 2>/dev/null || true"
        ++ [
          "iptables -w -t nat -D POSTROUTING -s ${warriorSubnet} ! -d ${warriorSubnet} -j SNAT --to-source ${warriorEgressIp} 2>/dev/null || true"
        ]
      );
    };
  };

  services.tailscale = {
    enable = true;
    useRoutingFeatures =
      if network.advertiseExitNode || network.subnets != [ ] then "server" else "client";
    openFirewall = true;
    # 再認証時に既存 preference との差分で up が失敗しないよう reset し、
    # tag は初回認証で指定、その他の preference は set で再適用する。
    extraUpFlags = [
      "--advertise-tags=tag:server"
      "--reset"
    ];
    extraSetFlags = tailscaleSetFlags ++ hostnameFlag;
  };

  # Tailscale の node identity は system impermanence の有無に関わらず保持する。
  environment = {
    persistence."/persist".directories = [ "/var/lib/tailscale" ];

    # OCI CLI で確認した proxy pool の private IP をホストへ付与する。
    # SSH worker は /etc/crawler/oci-egress.json から明示的な egress を選ぶ。
    etc = {
      "crawler/oci-egress.json".source = ./crawler-egress.json;

      # コンテナからは同じ番号の19001-19020をhost.docker.internal経由で使う。
      "crawler/oci-egress-proxies.json".text = builtins.toJSON (
        lib.imap0 (index: entry: {
          inherit (entry) name public_ip;
          proxy = "http://host.docker.internal:${toString (19001 + index)}";
        }) pool
      );
    };
  };

  systemd.services = {
    # deploy の接続経路なので unit 差分だけでは daemon を再起動しない。
    # Tailscale の更新時は、別の接続経路を確保してから明示的に再起動する。
    tailscaled.restartIfChanged = lib.mkForce false;

    crawler-secondary-ips = mkSecondaryIpService {
      description = "OCI crawler 用 secondary private IP を付与";
      ips = privateIps;
      # Phase 4 Step 1: pool は egress VNIC 上にある。
      iface = hostVars.egress.interface;
    };

    globalping-secondary-ip = lib.mkIf globalpingEnabled (mkSecondaryIpService {
      description = "OCI Globalping probe 用 secondary private IP を付与";
      ips = [ globalpingPrivateIp ];
      before = [ "docker.service" ];
      # Phase 4 Step 1: globalping の IP は egress VNIC 上にある。
      iface = hostVars.egress.interface;
    });
  };
}
