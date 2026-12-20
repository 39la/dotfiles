locals {
  services = toset([
    "cloudtrace.googleapis.com",
    "cloudresourcemanager.googleapis.com",
    "iam.googleapis.com",
    "logging.googleapis.com",
    "monitoring.googleapis.com",
    "pubsub.googleapis.com",
  ])
}

resource "google_project_service" "observability" {
  provider = google.operator
  for_each = local.services

  project            = var.project_id
  service            = each.value
  disable_on_destroy = false

  lifecycle {
    prevent_destroy = true
  }
}
