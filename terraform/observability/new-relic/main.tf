removed {
  from = newrelic_api_access_key.observability_ingest

  lifecycle {
    destroy = false
  }
}

resource "newrelic_one_dashboard_json" "signal_matrix" {
  account_id = var.account_id
  json       = templatefile("${path.module}/dashboard.json.tftpl", { account_id = var.account_id })

  lifecycle {
    prevent_destroy = true
  }
}
