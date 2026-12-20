output "dashboard_id" {
  description = "Datadog signal matrix dashboard ID."
  value       = datadog_dashboard_json.signal_matrix.id
}
