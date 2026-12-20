variable "api_key" {
  description = "Datadog API key used by the provider bootstrap."
  type        = string
  sensitive   = true
}

variable "app_key" {
  description = "Datadog application key with dashboards_read/write for Terraform."
  type        = string
  sensitive   = true
}

variable "api_url" {
  description = "Datadog site API URL."
  type        = string
  default     = "https://api.us5.datadoghq.com"
}
