# Globalping probe 用の専用 public IP。
#
# 既存サービスや crawler pool とは別の reserved public IP を 1 本確保し、
# probe からの外向き計測トラフィックによる評判・abuse の影響を分離する。
# OCI は public IPv4 を課金しないため追加費用は無い。

resource "oci_core_private_ip" "globalping" {
  # egress VNIC に secondary private IP を追加する (Phase 4 Step 1)。
  # アドレスは VNIC 間移動 (再作成) でも変わらないよう明示する。
  vnic_id      = oci_core_vnic_attachment.egress.vnic_id
  ip_address   = "10.42.0.101"
  display_name = "globalping-probe"

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_core_public_ip" "globalping" {
  compartment_id = local.compartment_id
  display_name   = "globalping-probe"
  lifetime       = "RESERVED"
  private_ip_id  = oci_core_private_ip.globalping.id

  lifecycle {
    prevent_destroy = true
  }
}
