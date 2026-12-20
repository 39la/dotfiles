output "observability_api_key" {
  description = "Datadog API key for Alloy OTLP canary ingest."
  value       = datadog_api_key.observability_ingest.key
  sensitive   = true
}

output "terraform_application_key" {
  description = "Datadog application key with dashboard read/write scopes."
  value       = datadog_application_key.terraform_operator.key
  sensitive   = true
}

output "dashboard_id" {
  description = "Datadog signal matrix dashboard ID."
  value       = datadog_dashboard_json.signal_matrix.id
}
