resource "oci_core_vcn" "main" {
  compartment_id = local.compartment_id
  cidr_blocks    = ["10.42.0.0/16"]
  display_name   = "vcn-for-always-free"
  dns_label      = "alwaysfree"

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_core_subnet" "public" {
  compartment_id             = local.compartment_id
  vcn_id                     = oci_core_vcn.main.id
  cidr_block                 = "10.42.0.0/24"
  display_name               = "public-subnet"
  prohibit_public_ip_on_vnic = false
  route_table_id             = oci_core_default_route_table.default.id
  security_list_ids          = [oci_core_default_security_list.default.id]
  dns_label                  = "public"

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_core_internet_gateway" "main" {
  compartment_id = local.compartment_id
  vcn_id         = oci_core_vcn.main.id
  display_name   = "Internet Freeway"
  enabled        = true

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_core_default_route_table" "default" {
  manage_default_resource_id = oci_core_vcn.main.default_route_table_id
  compartment_id             = local.compartment_id
  display_name               = "Default Route Table for vcn-for-always-free"

  route_rules {
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
    network_entity_id = oci_core_internet_gateway.main.id
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_core_default_security_list" "default" {
  manage_default_resource_id = oci_core_vcn.main.default_security_list_id
  compartment_id             = local.compartment_id
  display_name               = "Default Security List for vcn-for-always-free"

  ingress_security_rules {
    protocol    = "6"
    source      = "10.42.0.0/24"
    source_type = "CIDR_BLOCK"
    stateless   = false
    tcp_options {
      min = 22
      max = 22
    }
  }

  ingress_security_rules {
    protocol    = "1"
    source      = "0.0.0.0/0"
    source_type = "CIDR_BLOCK"
    stateless   = false
    icmp_options {
      type = 3
      code = 4
    }
  }

  ingress_security_rules {
    protocol    = "1"
    source      = "10.42.0.0/16"
    source_type = "CIDR_BLOCK"
    stateless   = false
    icmp_options {
      type = 3
    }
  }

  egress_security_rules {
    protocol         = "all"
    destination      = "0.0.0.0/0"
    destination_type = "CIDR_BLOCK"
    stateless        = false
  }

  lifecycle {
    prevent_destroy = true
  }
}

# primary VNIC の primary private IP を引く (tor / proxy-pool と同じ
# vnic_attachments 経由のパターンで、primary だけを is_primary で選ぶ)。
data "oci_core_private_ips" "primary" {
  vnic_id = local.primary_vnic_id
}

resource "oci_core_public_ip" "reserved" {
  compartment_id = local.compartment_id
  display_name   = "example"
  lifetime       = "RESERVED"
  # ホストの恒久的な表の顔。旧 ephemeral (203.0.113.21) は削除済みで、
  # private IP への public IP 割当は1つだけという OCI の制約のため
  # 付け替えは「ephemeral 削除 -> reserved 割当」の順で行った (2026-11-23)。
  private_ip_id = one([for ip in data.oci_core_private_ips.primary.private_ips : ip.id if ip.is_primary])

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_core_network_security_group" "minecraft" {
  compartment_id = local.compartment_id
  vcn_id         = oci_core_vcn.main.id
  display_name   = "minecraft"

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_core_network_security_group_security_rule" "minecraft_tcp" {
  network_security_group_id = oci_core_network_security_group.minecraft.id
  direction                 = "INGRESS"
  protocol                  = "6"
  source                    = "0.0.0.0/0"
  source_type               = "CIDR_BLOCK"
  description               = "Public Minecraft Java server"

  tcp_options {
    destination_port_range {
      min = 25565
      max = 25565
    }
  }
}

resource "oci_core_network_security_group" "tailscale" {
  compartment_id = local.compartment_id
  vcn_id         = oci_core_vcn.main.id
  display_name   = "tailscale"

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_core_network_security_group_security_rule" "tailscale_udp" {
  network_security_group_id = oci_core_network_security_group.tailscale.id
  direction                 = "INGRESS"
  protocol                  = "17"
  source                    = "0.0.0.0/0"
  source_type               = "CIDR_BLOCK"
  description               = "Tailscale IPv4 direct connections"

  udp_options {
    destination_port_range {
      min = 41641
      max = 41641
    }
  }
}
