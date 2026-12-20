variable "region" {
  description = "AWS region containing the CloudWatch log groups collected by Alloy."
  type        = string
  default     = "ap-northeast-1"
}

variable "runtime_user_name" {
  description = "Dedicated IAM user used only by Alloy's CloudWatch reader."
  type        = string
  default     = "dotfiles-observability-alloy"
}

variable "policy_name" {
  description = "Name of the read-only CloudWatch Logs policy."
  type        = string
  default     = "dotfiles-observability-cloudwatch-read"
}

variable "log_group_prefix" {
  description = "CloudWatch Logs group-name prefix used by Alloy autodiscovery and the runtime IAM boundary."
  type        = string
  default     = "/"

  validation {
    condition     = length(trimspace(var.log_group_prefix)) > 0
    error_message = "Set a non-empty log_group_prefix to keep runtime log access scoped."
  }
}

variable "runtime_permissions_boundary_arn" {
  description = "ARN of the separately managed permissions boundary attached to the Alloy runtime user."
  type        = string
  default     = "arn:aws:iam::209855137803:policy/dotfiles-observability-runtime-boundary"

  validation {
    condition     = can(regex("^arn:[^:]+:iam::[0-9]{12}:policy/.+", var.runtime_permissions_boundary_arn))
    error_message = "Set the IAM permissions boundary policy ARN for this account."
  }
}
