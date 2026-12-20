variable "api_key" {
  description = "Datadog API key used with the access-management application key."
  type        = string
  sensitive   = true
}

variable "app_key" {
  description = "Datadog application key with API/app-key management scopes."
  type        = string
  sensitive   = true
}

variable "api_url" {
  description = "Datadog site API URL."
  type        = string
  default     = "https://api.us5.datadoghq.com"
}
