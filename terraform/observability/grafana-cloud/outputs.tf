output "operator_token" {
  description = "Grafana Cloud organization operator token; store in Keychain and never in runtime env."
  value       = grafana_cloud_access_policy_token.terraform_operator.token
  sensitive   = true
}

output "ingest_token" {
  description = "Stack-scoped write-only token used by Alloy canary destinations."
  value       = grafana_cloud_access_policy_token.ingest.token
  sensitive   = true
}

output "stack_dashboard_token" {
  description = "Grafana Cloud stack dashboard (Editor) service-account token used by the dashboard provider."
  value       = grafana_cloud_stack_service_account_token.dashboard.key
  sensitive   = true
}
