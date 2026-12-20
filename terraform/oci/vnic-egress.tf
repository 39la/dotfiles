# Phase 4: egress 用 secondary VNIC (VNIC 4枚分割 Step 1)。
#
# proxy pool (20本) と globalping の secondary private IP を primary VNIC
# から分離してこの VNIC に載せる。ingress は持たない (NSG を付けない)
# こと自体が「送信専用」の宣言になる。
#
# ホスト側の配管 (NetworkManager unmanaged + 静的割当 + table 1002 の
# policy routing) は hosts/oci-nixcloud/secondary-vnics.nix が担う。
# VNIC 自身の primary private IP はサービスには使わず、egress iface の
# 静的割当と table の src にだけ使う。

resource "oci_core_vnic_attachment" "egress" {
  instance_id = oci_core_instance.main.id

  create_vnic_details {
    subnet_id              = oci_core_subnet.public.id
    display_name           = "egress"
    assign_public_ip       = false
    skip_source_dest_check = false
    hostname_label         = "egress"
  }
}

# egress VNIC 自身の primary private IP (vars.nix への転記用)。
data "oci_core_private_ips" "egress" {
  vnic_id = oci_core_vnic_attachment.egress.vnic_id
}
