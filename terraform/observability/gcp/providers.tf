# 通常運用は operator を impersonate する alias provider で行い、
# IAM リソースだけを管理者 credential の default provider で扱う（案A: 完全統一）。
provider "google" {
  project = var.project_id
}

provider "google" {
  alias                       = "operator"
  project                     = var.project_id
  impersonate_service_account = local.operator_service_account_email
}

locals {
  operator_service_account_email = "${var.operator_service_account_id}@${var.project_id}.iam.gserviceaccount.com"
}
