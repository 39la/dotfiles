# Grafana Monitoring Viewer の自 project 側 binding。
# SA 本体は saqula-479720 側の terraform/gcp root が所有するため、member は文字列で参照する。

resource "google_project_iam_member" "grafana_monitoring" {
  project = var.project_id
  role    = "roles/monitoring.viewer"
  member  = "serviceAccount:grafana-monitoring@saqula-479720.iam.gserviceaccount.com"

  lifecycle {
    prevent_destroy = true
  }
}
