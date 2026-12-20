locals {
  runtime_roles = toset([
    "roles/cloudtrace.agent",
    "roles/logging.logWriter",
  ])
}

resource "google_service_account" "runtime" {
  account_id   = var.runtime_service_account_id
  display_name = "Dotfiles observability runtime"
  description  = "Least-privilege runtime identity for Alloy Cloud Logging input and canary telemetry."

  lifecycle {
    prevent_destroy = true
  }
}

resource "google_project_iam_member" "runtime" {
  for_each = local.runtime_roles

  project = var.project_id
  role    = each.value
  member  = "serviceAccount:${google_service_account.runtime.email}"

  lifecycle {
    prevent_destroy = true
  }
}

resource "google_service_account_key" "runtime" {
  service_account_id = google_service_account.runtime.name
  private_key_type   = "TYPE_GOOGLE_CREDENTIALS_FILE"
  deletion_policy    = "PREVENT"

  depends_on = [google_project_iam_member.runtime]

  lifecycle {
    prevent_destroy = true
  }
}
