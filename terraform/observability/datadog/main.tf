resource "datadog_api_key" "observability_ingest" {
  name = "dotfiles-observability-ingest"

  lifecycle {
    prevent_destroy = true
  }
}

resource "datadog_application_key" "terraform_operator" {
  name = "dotfiles-terraform"
  scopes = [
    "api_keys_read",
    "api_keys_write",
    "dashboards_read",
    "dashboards_write",
    "user_app_keys",
  ]

  lifecycle {
    prevent_destroy = true
  }
}

resource "datadog_dashboard_json" "signal_matrix" {
  dashboard = file("${path.module}/dashboard.json")

  lifecycle {
    prevent_destroy = true
  }
}
