# lab VNIC (Phase 4 第1歩): OCI secondary VNIC のホスト配管パターン。
#
# secondary VNIC は primary と違い DHCP が素直に効かない。実測でも
# NetworkManager の内蔵 DHCP は activation に失敗し続け、その失敗
# サイクル (約45秒ごと) が手動で付けたアドレスを flush してしまった。
# Oracle の secondary VNIC ガイドも静的割当 + VNIC ごとの routing
# table が型なので、それに従う:
#
# - アドレスは Terraform が割り当てた値を vars.nix に転記し静的に付ける
#   (tor / globalping の secondary IP と同じ流儀)。
# - この iface は NetworkManager の管理外にする (unmanaged)。
#   NM に触らせると上記の flush が再発する。
# - 送信元が lab アドレスの通信は専用 table で返す (policy routing)。
#   table 内に default も入れるのは、route が無いときに main table へ
#   フォールスルーして primary から出てしまうのを防ぐため。OCI 側の
#   lab route table には IGW / NAT へのルートが無いので、この default
#   があってもインターネットへは出られない (private subnet の意図通り)。
# - main table の default route は primary (enp0s6) のまま一切奪わない。
#
# 今後の VNIC 分割 (egress / public) では、この節を iface / subnet /
# table を変えて使い回す想定。
{
  hostVars,
  lib,
  pkgs,
  ...
}:
let
  inherit (hostVars) lab;
  labEnabled = lab.address != null;
  table = toString lab.table;
in
{
  networking.networkmanager.unmanaged = lib.mkIf labEnabled [
    "interface-name:${lab.interface}"
  ];

  systemd.services.lab-vnic = lib.mkIf labEnabled {
    description = "OCI lab VNIC に静的アドレスと policy routing を設定";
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
      iface=${lib.escapeShellArg lab.interface}
      ip link set "$iface" up
      ip addr replace ${lab.address}/${toString lab.prefixLength} dev "$iface" noprefixroute
      ip route replace ${lab.subnet} dev "$iface" src ${lab.address} table ${table}
      ip route replace ${lab.vcnCidr} via ${lab.gateway} dev "$iface" table ${table}
      ip route replace default via ${lab.gateway} dev "$iface" table ${table}
      ip rule del from ${lab.address}/32 lookup ${table} priority ${table} 2>/dev/null || true
      ip rule add from ${lab.address}/32 lookup ${table} priority ${table}
    '';
  };
}
