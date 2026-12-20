# secondary VNIC (egress / public) のホスト配管。lab.nix で確立した
# パターンの一般化:
#
# - 対象 iface は NetworkManager の管理外にする (NM の自動 DHCP 失敗
#   サイクルが手動アドレスを flush するため)。
# - アドレスは Terraform の割当値を vars.nix に転記し、systemd oneshot
#   で静的に付ける。
# - 送信元がその VNIC のアドレス群の通信は専用 routing table で返す
#   (policy routing)。table 内に default も入れるのは、main table へ
#   フォールスルーして primary (enp0s6) から出てしまうのを防ぐため。
# - main table の default route は primary のまま一切奪わない。
# - SNAT / reverse NAT されて出ていく docker 網は、転送パケットの
#   経路決定が NAT 前の送信元で決まるため、subnet 自体の rule も要る
#   (vars の forwardSubnets)。
#
# egress (table 1002): pool 20本 + globalping の送信元を egress iface
# 経由にする。アドレス自体の iface への付与は network.nix の
# crawler-secondary-ips / globalping-secondary-ip が担う。
# public (table 1003): Tor (tor.nix の tor-secondary-ips が付与) と
# Minecraft の公開面を担う。
{
  hostVars,
  lib,
  pkgs,
  ...
}:
let
  pool = builtins.fromJSON (builtins.readFile ./crawler-egress.json);

  mkVnicService = description: cfg: ruleAddrs: {
    inherit description;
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
      iface=${lib.escapeShellArg cfg.interface}
      ip link set "$iface" up
      ip addr replace ${cfg.address}/${toString cfg.prefixLength} dev "$iface" noprefixroute
      ip route replace ${cfg.subnet} dev "$iface" src ${cfg.address} table ${toString cfg.table}
      ip route replace default via ${cfg.gateway} dev "$iface" table ${toString cfg.table}
      ${lib.concatMapStringsSep "\n" (addr: ''
        ip rule del from ${addr}/32 lookup ${toString cfg.table} priority ${toString cfg.table} 2>/dev/null || true
        ip rule add from ${addr}/32 lookup ${toString cfg.table} priority ${toString cfg.table}
      '') ruleAddrs}
      ${lib.concatMapStringsSep "\n" (subnet: ''
        ip rule del from ${subnet} lookup ${toString cfg.table} priority ${toString cfg.table} 2>/dev/null || true
        ip rule add from ${subnet} lookup ${toString cfg.table} priority ${toString cfg.table}
      '') cfg.forwardSubnets}
    '';
  };

  inherit (hostVars) egress;
  egressEnabled = egress.address != null;
  # egress の rule 対象: VNIC 自身の primary + pool 全アドレス + globalping。
  egressRuleAddrs = [
    egress.address
    hostVars.globalping.privateIp
  ]
  ++ map (entry: entry.private_ip) pool;

  inherit (hostVars) public;
  publicEnabled = public.address != null;
  # public の rule 対象: VNIC 自身の primary + Tor 2本。
  publicRuleAddrs = [
    public.address
    hostVars.tor.relay.privateIp
    hostVars.tor.bridge.privateIp
  ];
in
{
  networking.networkmanager.unmanaged =
    lib.optionals egressEnabled [ "interface-name:${egress.interface}" ]
    ++ lib.optionals publicEnabled [ "interface-name:${public.interface}" ];

  systemd.services.egress-vnic = lib.mkIf egressEnabled (
    mkVnicService "OCI egress VNIC に静的アドレスと policy routing を設定" egress egressRuleAddrs
  );

  systemd.services.public-vnic = lib.mkIf publicEnabled (
    mkVnicService "OCI public VNIC に静的アドレスと policy routing を設定" public publicRuleAddrs
  );
}
