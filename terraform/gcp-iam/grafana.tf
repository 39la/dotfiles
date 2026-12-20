# Grafana Monitoring Viewer identity（2026-11-23 に gcloud で手動作成したものを
# 2026-11-24 に Terraform 化）。SA 本体と自 project 側 binding はこの root が所有し、
# observability-509319 側 binding は observability/gcp-iam root が所有する。

resource "google_service_account" "grafana_monitoring" {
  project      = var.project_id
  account_id   = "grafana-monitoring"
  display_name = "Grafana Monitoring Viewer"

  lifecycle {
    prevent_destroy = true
  }
}

resource "google_project_iam_member" "grafana_monitoring" {
  project = var.project_id
  role    = "roles/monitoring.viewer"
  member  = "serviceAccount:${google_service_account.grafana_monitoring.email}"
}

# 鍵は observability/gcp-iam の runtime 鍵と同じ方式で TF 管理する
# （google_service_account_key + sensitive output、秘密は state のみに保存）。
# 既存の手動キー fa105f87… は import できないため、新キーを発行して差し替える。
resource "google_service_account_key" "grafana_monitoring" {
  service_account_id = google_service_account.grafana_monitoring.name
  private_key_type   = "TYPE_GOOGLE_CREDENTIALS_FILE"
  deletion_policy    = "PREVENT"

  lifecycle {
    prevent_destroy = true
  }
}

output "grafana_monitoring_credentials_json" {
  description = "Grafana monitoring SA の credentials JSON。bundle の age secret へ移して使う。"
  value       = google_service_account_key.grafana_monitoring.private_key
  sensitive   = true
}
