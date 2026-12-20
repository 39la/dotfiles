variable "operator_token" {
  description = "Grafana Cloud organization access policy token used only for IAM/bootstrap operations."
  type        = string
  sensitive   = true
}

variable "stack_slug" {
  description = "Grafana Cloud stack slug."
  type        = string
  default     = "nand"
}

variable "cloud_region" {
  description = "Grafana Cloud API region for organization-scoped access policies."
  type        = string
  default     = "prod-ap-northeast-0"
}

variable "organization_id" {
  description = "Grafana Cloud organization ID."
  type        = number
  default     = 1843818
}
