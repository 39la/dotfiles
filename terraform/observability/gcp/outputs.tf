output "runtime_service_account_email" {
  description = "GCP runtime service account email for Alloy."
  value       = google_service_account.runtime.email
}

output "runtime_credentials_json" {
  description = "ADC JSON for Alloy runtime; store only in ragenix."
  value       = google_service_account_key.runtime.private_key
  sensitive   = true
}

output "subscription_name" {
  description = "Pub/Sub subscription consumed by Alloy."
  value       = google_pubsub_subscription.logs.name
}

output "operator_service_account_email" {
  description = "Terraform operator service account email。"
  value       = google_service_account.operator.email
}
