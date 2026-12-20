variable "project_id" {
  description = "通常のGCP基盤を管理するproject ID。"
  type        = string
  default     = "saqula-479720"
}

variable "operator_service_account_id" {
  description = "Terraform operator service account の ID。"
  type        = string
  default     = "dotfiles-gcp-tf"
}

variable "runtime_service_account_id" {
  description = "Compute Engine VMへ割り当てる runtime service account の ID。"
  type        = string
  default     = "dotfiles-gce-runtime"
}

variable "bootstrap_admin_member" {
  description = "operator service accountをimpersonateする管理者principal。例: user:admin@example.com。"
  type        = string

  validation {
    condition     = can(regex("^(user|group|serviceAccount):.+$", var.bootstrap_admin_member))
    error_message = "IAM member形式でprincipalを指定してください。"
  }
}

variable "remove_legacy_editor_bindings" {
  description = "VM移行と既存workloadの権限確認後に、project直付けroles/editorをすべて除去する。"
  type        = bool
  default     = false
}
