resource "oci_core_instance" "main" {
  availability_domain = var.availability_domain
  compartment_id      = local.compartment_id
  display_name        = "Always Free: Arm"
  shape               = "VM.Standard.A1.Flex"

  shape_config {
    ocpus         = 4
    memory_in_gbs = 24
  }

  create_vnic_details {
    # public IP は network.tf の reserved (example) を private_ip_id で割り当てる。
    # ephemeral を再生成しないよう false (この属性は ignore_changes 対象なので
    # 既存 VNIC への影響はない)。
    assign_public_ip = false
    hostname_label   = "arm"
    nsg_ids = [
      oci_core_network_security_group.tailscale.id,
    ]
    subnet_id              = oci_core_subnet.public.id
    skip_source_dest_check = false
  }

  source_details {
    source_id   = var.image_ocid
    source_type = "image"
  }

  lifecycle {
    prevent_destroy = true
    ignore_changes = [
      create_vnic_details[0].assign_public_ip,
      create_vnic_details[0].hostname_label,
      shape_config[0].baseline_ocpu_utilization,
      source_details[0].boot_volume_size_in_gbs,
    ]
  }
}
