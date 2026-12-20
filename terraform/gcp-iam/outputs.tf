output "operator_service_account_email" {
  description = "Terraform operator service account email。"
  value       = google_service_account.operator.email
}

output "runtime_service_account_email" {
  description = "Compute Engine runtime service account email。"
  value       = google_service_account.runtime.email
}
