resource "datadog_dashboard_json" "signal_matrix" {
  dashboard = file("${path.module}/dashboard.json")

  lifecycle {
    prevent_destroy = true
  }
}
