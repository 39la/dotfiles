variable "api_key" {
  description = "Datadog API key used with the dashboard application key."
  type        = string
  sensitive   = true
}

variable "app_key" {
  description = "Datadog application key limited to dashboards_read/write for Terraform."
  type        = string
  sensitive   = true
}

variable "api_url" {
  description = "Datadog site API URL."
  type        = string
  default     = "https://api.us5.datadoghq.com"
}
