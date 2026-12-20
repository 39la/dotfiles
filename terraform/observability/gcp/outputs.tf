output "runtime_service_account_email" {
  description = "GCP runtime service account email for Alloy."
  value       = local.runtime_service_account_email
}

output "subscription_name" {
  description = "Pub/Sub subscription consumed by Alloy."
  value       = google_pubsub_subscription.logs.name
}

output "operator_service_account_email" {
  description = "Terraform operator service account email。"
  value       = local.operator_service_account_email
}
