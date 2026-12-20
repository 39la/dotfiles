locals {
  services = toset([
    "billingbudgets.googleapis.com",
    "cloudresourcemanager.googleapis.com",
    "compute.googleapis.com",
    "iam.googleapis.com",
    "serviceusage.googleapis.com",
  ])
}

resource "google_project_service" "managed" {
  provider = google.operator
  for_each = local.services

  project            = var.project_id
  service            = each.value
  disable_on_destroy = false

  lifecycle {
    prevent_destroy = true
  }
}
