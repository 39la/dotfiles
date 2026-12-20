variable "project_id" {
  description = "GCP project receiving Cloud Logging and Cloud Trace canary data."
  type        = string
  default     = "observability-509319"
}

variable "runtime_service_account_id" {
  description = "Service account used by Alloy to pull Pub/Sub and write canary telemetry."
  type        = string
  default     = "dotfiles-observability"
}

variable "operator_service_account_id" {
  description = "Terraform operator service account の ID。"
  type        = string
  default     = "dotfiles-observability-tf"
}

variable "bootstrap_admin_member" {
  description = "operator service accountをimpersonateする管理者principal。例: user:admin@example.com。"
  type        = string

  validation {
    condition     = can(regex("^(user|group|serviceAccount):.+$", var.bootstrap_admin_member))
    error_message = "IAM member形式でprincipalを指定してください。"
  }
}
