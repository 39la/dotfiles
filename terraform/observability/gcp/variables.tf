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

variable "sink_name" {
  description = "Project log sink forwarding logs to Pub/Sub."
  type        = string
  default     = "dotfiles-observability-alloy"
}

variable "topic_name" {
  description = "Pub/Sub topic receiving the project log sink."
  type        = string
  default     = "dotfiles-observability-logs"
}

variable "subscription_name" {
  description = "Pub/Sub subscription pulled by loki.source.gcplog."
  type        = string
  default     = "dotfiles-observability"
}

variable "canary_log_name" {
  description = "Log name used by the existing Alloy canary exporter and excluded from the sink."
  type        = string
  default     = "dotfiles-observability"
}

variable "dashboard_display_name" {
  description = "GCP Monitoring dashboard display name."
  type        = string
  default     = "Dotfiles Cloud Logging and Trace"
}
