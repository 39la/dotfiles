# Phase 4 第1歩: lab 用 secondary VNIC と private subnet。
#
# 本番 IP (pool / tor / globalping / primary reserved) は primary VNIC の
# まま一切動かさない。lab は public IP を持たず、IGW への route も無い
# private subnet に置き、VNIC 分割のホスト配管 (第2 iface の DHCP +
# policy routing) を確立するための実験枠として使う。

resource "oci_core_route_table" "lab" {
  compartment_id = local.compartment_id
  vcn_id         = oci_core_vcn.main.id
  display_name   = "lab-private"

  # route_rules は意図的に空。VCN ローカルルート (10.42.0.0/16) のみで、
  # IGW / NAT への default route は入れない。default route table は
  # public subnet と共有なので流用しない。

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_core_security_list" "lab" {
  compartment_id = local.compartment_id
  vcn_id         = oci_core_vcn.main.id
  display_name   = "lab-private"

  # SL と NSG は union 評価なので、lab の判断は基本 NSG 側に寄せる。
  # SL は VCN 内 (10.42.0.0/16) のみ許可の最小にし、egress も VCN 内に
  # 閉じることで、route を誤って足しても外へ出ない二重化にする。
  ingress_security_rules {
    protocol    = "all"
    source      = "10.42.0.0/16"
    source_type = "CIDR_BLOCK"
    stateless   = false
  }

  egress_security_rules {
    protocol         = "all"
    destination      = "10.42.0.0/16"
    destination_type = "CIDR_BLOCK"
    stateless        = false
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_core_subnet" "lab" {
  compartment_id             = local.compartment_id
  vcn_id                     = oci_core_vcn.main.id
  cidr_block                 = "10.42.1.0/24"
  display_name               = "lab-private"
  prohibit_public_ip_on_vnic = true
  route_table_id             = oci_core_route_table.lab.id
  security_list_ids          = [oci_core_security_list.lab.id]
  dns_label                  = "lab"

  lifecycle {
    prevent_destroy = true
  }
}

# 将来の lab 実験で ingress ルールを足す器。現時点ではルールなし (空)。
resource "oci_core_network_security_group" "lab" {
  compartment_id = local.compartment_id
  vcn_id         = oci_core_vcn.main.id
  display_name   = "lab"

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_core_vnic_attachment" "lab" {
  instance_id = oci_core_instance.main.id

  create_vnic_details {
    subnet_id              = oci_core_subnet.lab.id
    display_name           = "lab"
    assign_public_ip       = false
    nsg_ids                = [oci_core_network_security_group.lab.id]
    skip_source_dest_check = false
    hostname_label         = "lab"
  }
}
