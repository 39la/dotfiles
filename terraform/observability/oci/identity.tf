resource "oci_identity_dynamic_group" "connectors" {
  compartment_id = var.tenancy_ocid
  description    = "Connector Hub service connectors publishing observability logs."
  matching_rule  = "ALL {resource.type = 'serviceconnector', resource.compartment.id = '${var.compartment_ocid}'}"
  name           = var.connector_dynamic_group_name

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_identity_policy" "observability" {
  compartment_id = var.tenancy_ocid
  description    = "Least-privilege OCI Streaming and Connector Hub permissions for observability."
  name           = "dotfiles-observability-logging"
  statements = [
    "Allow dynamic-group ${oci_identity_dynamic_group.connectors.name} to use stream-push in compartment id ${var.compartment_ocid} where target.stream.id = '${oci_streaming_stream.logs.id}'",
    "Allow dynamic-group ${oci_identity_dynamic_group.connectors.name} to read log-content in compartment id ${var.compartment_ocid}",
  ]

  lifecycle {
    prevent_destroy = true
  }
}
