data "grafana_data_source" "metrics" {
  provider = grafana.stack
  name     = var.metrics_datasource_name
}

data "grafana_data_source" "logs" {
  provider = grafana.stack
  name     = var.logs_datasource_name
}

data "grafana_data_source" "traces" {
  provider = grafana.stack
  name     = var.traces_datasource_name
}

data "grafana_data_source" "profiles" {
  provider = grafana.stack
  name     = var.profiles_datasource_name
}

locals {
  dashboard_json = replace(
    replace(
      replace(
        replace(file("${path.module}/dashboard.json"),
        "\"__METRICS_DATASOURCE__\"", jsonencode(data.grafana_data_source.metrics.name)),
      "\"__LOGS_DATASOURCE__\"", jsonencode(data.grafana_data_source.logs.name)),
    "\"__TRACES_DATASOURCE__\"", jsonencode(data.grafana_data_source.traces.name)),
  "\"__PROFILES_DATASOURCE__\"", jsonencode(data.grafana_data_source.profiles.name))
}

resource "grafana_dashboard" "canary_matrix" {
  provider    = grafana.stack
  folder      = grafana_folder.platform.uid
  config_json = local.dashboard_json
  overwrite   = true
  message     = "Terraform-managed Platform on Grafana Cloud"

  lifecycle {
    prevent_destroy = true
  }
}
