variable "api_token" {
  description = "Cloudflare zone-scoped API token for saqu.la (Zone Read, DNS Write, Zone Settings Write, Dynamic URL Redirects Write, Firewall Services Write, Zone WAF Write, Email Routing Rules Write, Logs Write, Bot Management Write, SSL and Certificates Write; account scope: Email Routing Addresses Write)."
  type        = string
  sensitive   = true
}

variable "account_id" {
  description = "Cloudflare account ID (Nandflare)."
  type        = string
  default     = "f1951e895caac3e3bbcc1b5bcfe1d74a"
}

variable "zone_id" {
  description = "Cloudflare zone ID for saqu.la."
  type        = string
  default     = "847ba8e1565383f390dd8e67d0b15e41"
}

variable "zone_name" {
  description = "Zone name."
  type        = string
  default     = "saqu.la"
}
