data "grafana_data_source" "metrics" {
  name = var.metrics_datasource_name
}

data "grafana_data_source" "logs" {
  name = var.logs_datasource_name
}

data "grafana_data_source" "traces" {
  name = var.traces_datasource_name
}

data "grafana_data_source" "profiles" {
  name = var.profiles_datasource_name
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
  folder      = grafana_folder.platform.uid
  config_json = local.dashboard_json
  overwrite   = true
  message     = "Terraform-managed Platform on Grafana Cloud"

  lifecycle {
    prevent_destroy = true
  }
}
