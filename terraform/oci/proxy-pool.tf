# proxy pool 用の private/public IP。
# OCI の public IPv4 は private IP に 1:1 で対応するため、各 public IP に
# secondary private IP を割り当てる。OS 側のアドレス設定と proxy 設定は別途行う。
#
# Phase 4 Step 1: pool は egress VNIC (vnic-egress.tf) に載せる。
# private IP のアドレスは crawler-egress.json と一致させて明示する
# (VNIC 間移動 = 再作成のため、自動割当にするとアドレスが変わってしまう)。

locals {
  proxy_pool_private_ips = {
    "1"  = "10.42.0.96"
    "2"  = "10.42.0.89"
    "3"  = "10.42.0.54"
    "4"  = "10.42.0.137"
    "5"  = "10.42.0.187"
    "6"  = "10.42.0.184"
    "7"  = "10.42.0.69"
    "8"  = "10.42.0.22"
    "9"  = "10.42.0.15"
    "10" = "10.42.0.45"
    "11" = "10.42.0.192"
    "12" = "10.42.0.179"
    "13" = "10.42.0.161"
    "14" = "10.42.0.62"
    "15" = "10.42.0.46"
    "16" = "10.42.0.80"
    "17" = "10.42.0.145"
    "18" = "10.42.0.91"
    "19" = "10.42.0.4"
    "20" = "10.42.0.131"
  }
}

resource "oci_core_private_ip" "proxy_pool" {
  for_each = toset([for number in range(var.proxy_pool_size) : tostring(number + 1)])

  vnic_id      = oci_core_vnic_attachment.egress.vnic_id
  ip_address   = local.proxy_pool_private_ips[each.key]
  display_name = "Proxy Pool Secondary #${each.key}"

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_core_public_ip" "proxy_pool" {
  for_each = oci_core_private_ip.proxy_pool

  compartment_id = local.compartment_id
  display_name   = "General Public IP Pool #${each.key}"
  lifetime       = "RESERVED"
  private_ip_id  = each.value.id

  lifecycle {
    prevent_destroy = true
  }
}
