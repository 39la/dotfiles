resource "oci_sch_service_connector" "logging" {
  for_each = var.source_log_ids

  compartment_id = var.compartment_ocid
  display_name   = "dotfiles-observability-${substr(sha1(each.value), 0, 8)}"
  description    = "OCI Logging to private Streaming for Alloy; source log IDs are supplied explicitly."

  source {
    kind = "logging"

    log_sources {
      compartment_id = var.compartment_ocid
      log_id         = each.value
    }
  }

  target {
    kind      = "streaming"
    stream_id = oci_streaming_stream.logs.id
  }

  state = "ACTIVE"

  lifecycle {
    prevent_destroy = true
  }
}
