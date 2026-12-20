output "compartment_id" {
  description = "AlwaysFreeCompaerment OCID (同一 root の compartment リソースを直接参照)。"
  value       = local.compartment_id
}

output "instance_id" {
  description = "Imported workload instance OCID."
  value       = oci_core_instance.main.id
}

output "data_volume_id" {
  description = "Imported nixcloud-storage volume OCID."
  value       = oci_core_volume.data.id
}

output "reserved_public_ip" {
  description = "Imported reserved public IP address."
  value       = oci_core_public_ip.reserved.ip_address
}

output "bastion_id" {
  description = "Emergency OCI Bastion OCID."
  value       = oci_bastion_bastion.emergency.id
}

output "tor_ips" {
  description = "Tor relay / WebTunnel bridge の public IP と secondary private IP。hosts/oci-nixcloud/vars.nix へ反映する。"
  value = {
    for name in local.tor_nodes : name => {
      public_ip  = oci_core_public_ip.tor[name].ip_address
      private_ip = oci_core_private_ip.tor[name].ip_address
    }
  }
}

output "proxy_pool" {
  description = "General Public IP Pool の番号、public IP、secondary private IP。"
  value = {
    for number, public_ip in oci_core_public_ip.proxy_pool : number => {
      name       = public_ip.display_name
      public_ip  = public_ip.ip_address
      private_ip = oci_core_private_ip.proxy_pool[number].ip_address
    }
  }
}

output "globalping_ip" {
  description = "Globalping probe の public IP と secondary private IP。hosts/oci-nixcloud/vars.nix へ反映する。"
  value = {
    public_ip  = oci_core_public_ip.globalping.ip_address
    private_ip = oci_core_private_ip.globalping.ip_address
  }
}

output "egress_vnic_ip" {
  description = "egress VNIC 自身の primary private IP。hosts/oci-nixcloud/vars.nix へ反映する。"
  value       = one([for ip in data.oci_core_private_ips.egress.private_ips : ip.ip_address if ip.is_primary])
}

output "public_vnic_ip" {
  description = "public VNIC 自身の primary private IP。hosts/oci-nixcloud/vars.nix へ反映する。"
  value       = one([for ip in data.oci_core_private_ips.public.private_ips : ip.ip_address if ip.is_primary])
}

output "minecraft_public_ip" {
  description = "Minecraft 案A の reserved public IP (mc.saqu.la の向き先)。"
  value       = oci_core_public_ip.minecraft.ip_address
}
