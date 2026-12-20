variable "stack_token" {
  description = "Grafana Cloud Stack Editor service-account token used for dashboard API operations."
  type        = string
  sensitive   = true
}

variable "stack_url" {
  description = "Grafana Cloud stack URL used by the dashboard provider."
  type        = string
  default     = "https://nand.grafana.net"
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
