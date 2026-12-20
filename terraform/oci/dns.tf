resource "oci_dns_zone" "public_forward" {
  compartment_id = local.compartment_id
  name           = "public.alwaysfree.oraclevcn.com"
  scope          = "PRIVATE"
  view_id        = var.dns_view_ocid
  zone_type      = "PRIMARY"

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_dns_zone" "reverse" {
  compartment_id = local.compartment_id
  name           = "0.10.in-addr.arpa"
  scope          = "PRIVATE"
  view_id        = var.dns_view_ocid
  zone_type      = "PRIMARY"

  lifecycle {
    prevent_destroy = true
  }
}
