output "stream_pool_id" {
  description = "Private OCI Streaming pool OCID."
  value       = oci_streaming_stream_pool.observability.id
}

output "stream_id" {
  description = "OCI stream OCID used by Connector Hub and Alloy."
  value       = oci_streaming_stream.logs.id
}

output "stream_messages_endpoint" {
  description = "Kafka-compatible stream endpoint for Alloy."
  value       = oci_streaming_stream.logs.messages_endpoint
}
