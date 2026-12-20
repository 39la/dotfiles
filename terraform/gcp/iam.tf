# IAM 部（旧 gcp-bootstrap/ から統合）。default provider（管理者 credential）で実行する。
# operator 自身と runtime identity、custom role、impersonation をここで所有し、
# workload 部（google.operator）からは IAM を変更できない。

resource "google_service_account" "operator" {
  project      = var.project_id
  account_id   = var.operator_service_account_id
  display_name = "Dotfiles GCP Terraform operator"
  description  = "通常のGCP Terraform root専用。鍵を作らずADC impersonationで使用する。"

  lifecycle {
    prevent_destroy = true
  }
}

resource "google_service_account" "runtime" {
  project      = var.project_id
  account_id   = var.runtime_service_account_id
  display_name = "Dotfiles Compute Engine runtime"
  description  = "管理対象VMのログ・メトリクス書き込み用identity。"

  lifecycle {
    prevent_destroy = true
  }
}

resource "google_project_iam_custom_role" "operator" {
  project     = var.project_id
  role_id     = "dotfilesGcpTerraform"
  title       = "Dotfiles GCP Terraform operator"
  description = "VM、firewall、API、project-scoped budgetの管理に限定したoperator role。"
  stage       = "GA"
  permissions = [
    "billing.resourcebudgets.read",
    "billing.resourcebudgets.write",
    "compute.disks.create",
    "compute.disks.delete",
    "compute.disks.get",
    "compute.disks.list",
    "compute.disks.use",
    "compute.firewalls.create",
    "compute.firewalls.delete",
    "compute.firewalls.get",
    "compute.firewalls.list",
    "compute.firewalls.update",
    "compute.globalOperations.get",
    "compute.images.get",
    "compute.instances.create",
    "compute.instances.delete",
    "compute.instances.get",
    "compute.instances.list",
    "compute.instances.setMetadata",
    "compute.instances.setScheduling",
    "compute.instances.setServiceAccount",
    "compute.instances.start",
    "compute.instances.stop",
    "compute.instances.setTags",
    "compute.instances.update",
    "compute.machineTypes.get",
    "compute.networks.get",
    "compute.networks.list",
    "compute.networks.updatePolicy",
    "compute.networks.use",
    "compute.networks.useExternalIp",
    "compute.subnetworks.get",
    "compute.subnetworks.list",
    "compute.subnetworks.use",
    "compute.subnetworks.useExternalIp",
    "compute.zoneOperations.get",
    "compute.zones.get",
    "compute.zones.list",
    "resourcemanager.projects.get",
    "serviceusage.services.enable",
    "serviceusage.services.get",
    "serviceusage.services.list",
    "serviceusage.services.use",
  ]

  lifecycle {
    prevent_destroy = true
  }
}

resource "google_project_iam_member" "operator" {
  project = var.project_id
  role    = google_project_iam_custom_role.operator.name
  member  = "serviceAccount:${google_service_account.operator.email}"
}

resource "google_service_account_iam_member" "operator_impersonation" {
  service_account_id = google_service_account.operator.name
  role               = "roles/iam.serviceAccountTokenCreator"
  member             = var.bootstrap_admin_member
}

resource "google_service_account_iam_member" "operator_attaches_runtime" {
  service_account_id = google_service_account.runtime.name
  role               = "roles/iam.serviceAccountUser"
  member             = "serviceAccount:${google_service_account.operator.email}"
}

resource "google_project_iam_member" "runtime" {
  for_each = toset([
    "roles/logging.logWriter",
    "roles/monitoring.metricWriter",
  ])

  project = var.project_id
  role    = each.value
  member  = "serviceAccount:${google_service_account.runtime.email}"
}

resource "google_project_iam_binding" "legacy_editor" {
  count = var.remove_legacy_editor_bindings ? 1 : 0

  project = var.project_id
  role    = "roles/editor"
  # project直付けroles/editor全体を空にするため、workload監査後だけ有効にする。
  members = []
}
