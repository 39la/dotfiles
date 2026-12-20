resource "datadog_api_key" "observability_ingest" {
  name = "dotfiles-observability-ingest"

  lifecycle {
    prevent_destroy = true
  }
}

resource "datadog_api_key" "dashboard" {
  name = "dotfiles-dashboard"

  lifecycle {
    prevent_destroy = true
  }
}

resource "datadog_application_key" "dashboard" {
  name = "dotfiles-dashboard"
  scopes = [
    "dashboards_read",
    "dashboards_write",
  ]

  lifecycle {
    prevent_destroy = true
  }
}

resource "datadog_application_key" "terraform_operator" {
  name = "dotfiles-terraform"
  scopes = [
    "api_keys_read",
    "api_keys_write",
    "user_app_keys",
  ]

  lifecycle {
    prevent_destroy = true
  }
}
