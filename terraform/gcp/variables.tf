variable "project_id" {
  description = "通常のGCP基盤を管理するproject ID。"
  type        = string
  default     = "saqula-479720"
}

variable "region" {
  description = "VMとdefault subnetが存在するregion。"
  type        = string
  default     = "us-west1"
}

variable "zone" {
  description = "既存VMのzone。"
  type        = string
  default     = "us-west1-a"
}

variable "network_name" {
  description = "既存VPC network名。"
  type        = string
  default     = "default"
}

variable "subnetwork_name" {
  description = "既存default VPCのauto-mode subnet名。"
  type        = string
  default     = "default"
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

variable "billing_account_id" {
  description = "このprojectに紐づくbilling account ID。アカウント全体ではなく、このprojectだけのbudgetを作る。"
  type        = string
}

variable "monthly_budget_amount" {
  description = "project-scoped budgetの月額上限。通貨単位と小数はbilling accountの通貨に合わせる。"
  type = object({
    units = number
    nanos = optional(number, 0)
  })

  validation {
    condition = (
      var.monthly_budget_amount.units >= 0 &&
      floor(var.monthly_budget_amount.units) == var.monthly_budget_amount.units &&
      var.monthly_budget_amount.nanos >= 0 &&
      var.monthly_budget_amount.nanos < 1000000000 &&
      (var.monthly_budget_amount.units > 0 || var.monthly_budget_amount.nanos > 0)
    )
    error_message = "budget額は正の数とし、unitsは整数、nanosは0以上1,000,000,000未満にしてください。"
  }
}
