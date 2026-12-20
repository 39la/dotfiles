output "observability_api_key" {
  description = "Datadog API key for Alloy OTLP canary ingest."
  value       = datadog_api_key.observability_ingest.key
  sensitive   = true
}

output "dashboard_api_key" {
  description = "Datadog API key paired with the dashboard application key."
  value       = datadog_api_key.dashboard.key
  sensitive   = true
}

output "dashboard_application_key" {
  description = "Datadog application key limited to dashboard read/write."
  value       = datadog_application_key.dashboard.key
  sensitive   = true
}

output "terraform_application_key" {
  description = "Datadog application key with API/app-key management scopes."
  value       = datadog_application_key.terraform_operator.key
  sensitive   = true
}
