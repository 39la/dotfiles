variable "region" {
  description = "AWS region where IAM Identity Center is homed (sso_region)."
  type        = string
  default     = "ap-northeast-1"
}

variable "account_id" {
  description = "The single AWS account managed by this home root."
  type        = string
  default     = "209855137803"
}

variable "admin_principal_id" {
  description = "Identity Store user id of the human administrator (ping@example.com)."
  type        = string
  default     = "07e46a38-f0c1-705c-818d-3b7686e4e066"
}
