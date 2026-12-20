resource "oci_streaming_stream_pool" "observability" {
  compartment_id = var.compartment_ocid
  name           = var.stream_pool_name

  kafka_settings {
    auto_create_topics_enable = false
    log_retention_hours       = 24
    num_partitions            = 1
  }

  private_endpoint_settings {
    nsg_ids   = var.private_nsg_ocids
    subnet_id = var.private_subnet_ocid
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_streaming_stream" "logs" {
  name               = var.stream_name
  partitions         = 1
  retention_in_hours = 24
  stream_pool_id     = oci_streaming_stream_pool.observability.id

  lifecycle {
    prevent_destroy = true
  }
}
