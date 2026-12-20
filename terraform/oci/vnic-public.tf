# VNIC 4枚フル分割 (Phase 4) Step 2: 公開サービス用 secondary VNIC。
# Tor (relay / bridge) と Minecraft をここに載せる。
# 設計: ~/workspace/servers/oci-vnic-4split-design-2026-11-23.md §3 / §5 Step 2
#
# NSG は移行の段ごとに #0 から付け替える (tor 系はこのファイル、
# minecraft は network.tf の NSG を別段で付け替える)。

resource "oci_core_vnic_attachment" "public" {
  instance_id = oci_core_instance.main.id

  create_vnic_details {
    subnet_id              = oci_core_subnet.public.id
    display_name           = "public"
    assign_public_ip       = false
    skip_source_dest_check = false
    hostname_label         = "public"
    # Tor / Minecraft の NSG は #0 から付け替える (Phase 4 Step 2)。
    nsg_ids = [
      oci_core_network_security_group.tor_relay.id,
      oci_core_network_security_group.tor_bridge.id,
      oci_core_network_security_group.minecraft.id,
    ]
  }
}

# public VNIC の primary private IP を引く (Minecraft reserved の割当先)。
data "oci_core_private_ips" "public" {
  vnic_id = oci_core_vnic_attachment.public.vnic_id
}

# Minecraft 案A (設計 §6-1): 専用 reserved public IP を public VNIC の
# primary private IP に割り当て、mc.saqu.la で受ける。
# primary (10.42.0.20) の reserved (oci_core_public_ip.reserved) と同じ型。
resource "oci_core_public_ip" "minecraft" {
  compartment_id = local.compartment_id
  display_name   = "minecraft"
  lifetime       = "RESERVED"
  private_ip_id  = one([for ip in data.oci_core_private_ips.public.private_ips : ip.id if ip.is_primary])
}
