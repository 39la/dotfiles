# IAM 部（旧 gcp-bootstrap/ から統合）。default provider（管理者 credential）で実行する。
# operator identity と impersonation をここで所有し、workload 部（google.operator）からは IAM を変更できない。
# operator の service account 鍵は廃止済み（impersonation のみ）。

resource "google_service_account" "operator" {
  account_id   = var.operator_service_account_id
  display_name = "Dotfiles observability Terraform operator"
  description  = "Dedicated operator identity for the provider-scoped observability Terraform root."

  lifecycle {
    prevent_destroy = true
  }
}

resource "google_project_iam_custom_role" "operator" {
  project     = var.project_id
  role_id     = "dotfilesObservabilityTerraform"
  title       = "Dotfiles observability Terraform operator"
  description = "Observability workload (sink / Pub/Sub / dashboard / API) 専用。IAM の変更権限は持たない。"
  stage       = "GA"
  permissions = [
    "iam.serviceAccounts.get",
    "logging.sinks.create",
    "logging.sinks.delete",
    "logging.sinks.get",
    "logging.sinks.list",
    "logging.sinks.update",
    "monitoring.dashboards.create",
    "monitoring.dashboards.delete",
    "monitoring.dashboards.get",
    "monitoring.dashboards.list",
    "monitoring.dashboards.update",
    "pubsub.subscriptions.create",
    "pubsub.subscriptions.delete",
    "pubsub.subscriptions.get",
    "pubsub.subscriptions.getIamPolicy",
    "pubsub.subscriptions.setIamPolicy",
    "pubsub.subscriptions.update",
    "pubsub.topics.attachSubscription",
    "pubsub.topics.create",
    "pubsub.topics.delete",
    "pubsub.topics.get",
    "pubsub.topics.getIamPolicy",
    "pubsub.topics.setIamPolicy",
    "pubsub.topics.update",
    "resourcemanager.projects.get",
    "serviceusage.services.get",
    "serviceusage.services.enable",
    "serviceusage.services.list",
  ]

  lifecycle {
    prevent_destroy = true
  }
}

resource "google_project_iam_member" "operator" {
  project = var.project_id
  role    = google_project_iam_custom_role.operator.name
  member  = "serviceAccount:${google_service_account.operator.email}"

  lifecycle {
    prevent_destroy = true
  }
}


resource "google_service_account_iam_member" "operator_impersonation" {
  service_account_id = google_service_account.operator.name
  role               = "roles/iam.serviceAccountTokenCreator"
  member             = var.bootstrap_admin_member

  lifecycle {
    prevent_destroy = true
  }
}
