# Tor 用の専用 public IP。
#
# 既存サービスの reserved public IP とは別に、relay と WebTunnel bridge の
# 2 本を確保し、評判や abuse をサービス公開 IP から分離する。OCI は public
# IPv4 を課金しないため追加費用は無い。Tor は secondary private IP に 1:1 NAT
# される public IP を広告する。

data "oci_core_vnic_attachments" "main" {
  compartment_id = local.compartment_id
  instance_id    = oci_core_instance.main.id
}

# primary VNIC の識別は nic_index ではできない (実測: secondary VNIC の
# attachment も nic_index = 0 を返すため、lab VNIC 追加後に
# one([... if nic_index == 0]) が2件マッチして plan が壊れた)。
# VNIC 自身の is_primary で識別する。
data "oci_core_vnic" "main" {
  for_each = toset([for attachment in data.oci_core_vnic_attachments.main.vnic_attachments : attachment.vnic_id])
  vnic_id  = each.value
}

locals {
  primary_vnic_id = one([for vnic in data.oci_core_vnic.main : vnic.vnic_id if vnic.is_primary])
}

locals {
  tor_nodes = toset(["relay", "bridge"])

  tor_relay_ingress = {
    relay-orport = {
      port        = 9001
      description = "Tor relay ORPort"
    }
  }

  tor_bridge_ingress = {
    bridge-https = {
      port        = 443
      description = "Tor WebTunnel bridge HTTPS"
    }
    bridge-http = {
      port        = 80
      description = "Tor WebTunnel bridge ACME and redirect"
    }
  }
}

locals {
  # Tor の private IP は VNIC 間移動 (再作成) でも変わらないよう明示する。
  tor_private_ips = {
    relay  = "10.42.0.119"
    bridge = "10.42.0.94"
  }
}

resource "oci_core_private_ip" "tor" {
  for_each = local.tor_nodes

  # public VNIC に secondary private IP を追加する (Phase 4 Step 2)。
  vnic_id      = oci_core_vnic_attachment.public.vnic_id
  ip_address   = local.tor_private_ips[each.key]
  display_name = "tor-${each.key}"

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_core_public_ip" "tor" {
  for_each = oci_core_private_ip.tor

  compartment_id = local.compartment_id
  display_name   = "tor-${each.key}"
  lifetime       = "RESERVED"
  private_ip_id  = each.value.id

  lifecycle {
    prevent_destroy = true
  }
}


resource "oci_core_network_security_group" "tor_relay" {
  compartment_id = local.compartment_id
  vcn_id         = oci_core_vcn.main.id
  display_name   = "tor-relay"

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_core_network_security_group" "tor_bridge" {
  compartment_id = local.compartment_id
  vcn_id         = oci_core_vcn.main.id
  display_name   = "tor-bridge"

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_core_network_security_group_security_rule" "tor_relay" {
  for_each = local.tor_relay_ingress

  network_security_group_id = oci_core_network_security_group.tor_relay.id
  direction                 = "INGRESS"
  protocol                  = "6"
  source                    = "0.0.0.0/0"
  source_type               = "CIDR_BLOCK"
  description               = each.value.description

  tcp_options {
    destination_port_range {
      min = each.value.port
      max = each.value.port
    }
  }
}

resource "oci_core_network_security_group_security_rule" "tor_bridge" {
  for_each = local.tor_bridge_ingress

  network_security_group_id = oci_core_network_security_group.tor_bridge.id
  direction                 = "INGRESS"
  protocol                  = "6"
  source                    = "0.0.0.0/0"
  source_type               = "CIDR_BLOCK"
  description               = each.value.description

  tcp_options {
    destination_port_range {
      min = each.value.port
      max = each.value.port
    }
  }
}
