resource "oci_bastion_bastion" "emergency" {
  bastion_type                 = "STANDARD"
  compartment_id               = local.compartment_id
  name                         = "oci-nixcloud-emergency"
  target_subnet_id             = oci_core_subnet.public.id
  client_cidr_block_allow_list = var.bastion_client_cidr_block_allow_list
  max_session_ttl_in_seconds   = 3600

  lifecycle {
    prevent_destroy = true
  }
}
