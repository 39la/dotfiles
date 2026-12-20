# 通常運用は operator を impersonate する。
# IAM / runtime identity は observability/gcp-iam root が所有する。
provider "google" {
  project                     = var.project_id
  impersonate_service_account = local.operator_service_account_email
}

provider "google" {
  alias                       = "operator"
  project                     = var.project_id
  impersonate_service_account = local.operator_service_account_email
}

locals {
  operator_service_account_email = "${var.operator_service_account_id}@${var.project_id}.iam.gserviceaccount.com"
  runtime_service_account_email  = "${var.runtime_service_account_id}@${var.project_id}.iam.gserviceaccount.com"
}
