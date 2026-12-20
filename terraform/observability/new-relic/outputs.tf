output "dashboard_guid" {
  description = "New Relic signal matrix dashboard GUID."
  value       = newrelic_one_dashboard_json.signal_matrix.guid
}
