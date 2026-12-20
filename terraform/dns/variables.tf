variable "api_token" {
  description = "Cloudflare zone-scoped API token for saqu.la (DNS Write is required)."
  type        = string
  sensitive   = true
}

variable "zone_id" {
  description = "Cloudflare zone ID for saqu.la."
  type        = string
  default     = "847ba8e1565383f390dd8e67d0b15e41"
}
