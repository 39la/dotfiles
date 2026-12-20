variable "api_key" {
  description = "USER API key belonging to the dedicated Terraform user; kept outside Terraform state."
  type        = string
  sensitive   = true
}

variable "account_id" {
  description = "New Relic account receiving the observability signals."
  type        = number
}

variable "region" {
  description = "New Relic data center region."
  type        = string
  default     = "US"
}
