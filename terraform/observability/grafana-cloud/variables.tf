variable "operator_token" {
  description = "Grafana Cloud organization access policy token used only for IAM bootstrap."
  type        = string
  sensitive   = true
}

variable "stack_token" {
  description = "Grafana Cloud Stack Editor service-account token used for dashboard API operations."
  type        = string
  sensitive   = true
}

variable "stack_slug" {
  description = "Grafana Cloud stack slug."
  type        = string
  default     = "nand"
}

variable "stack_url" {
  description = "Grafana Cloud stack URL used by the dashboard provider."
  type        = string
  default     = "https://nand.grafana.net"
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

variable "metrics_datasource_name" {
  description = "Managed Grafana Cloud metrics datasource name."
  type        = string
  default     = "grafanacloud-nand-prom"
}

variable "logs_datasource_name" {
  description = "Managed Grafana Cloud logs datasource name."
  type        = string
  default     = "grafanacloud-nand-logs"
}

variable "traces_datasource_name" {
  description = "Managed Grafana Cloud traces datasource name."
  type        = string
  default     = "grafanacloud-nand-traces"
}

variable "profiles_datasource_name" {
  description = "Managed Grafana Cloud profiles datasource name."
  type        = string
  default     = "grafanacloud-nand-profiles"
}

variable "folder_uid" {
  description = "Grafana Cloud folder UID for the managed dashboard."
  type        = string
  default     = "platform"
}
