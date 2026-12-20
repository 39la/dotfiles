output "zone_id" {
  description = "Managed zone ID."
  value       = cloudflare_zone.example_com.id
}

output "zone_status" {
  description = "Zone status as reported by Cloudflare."
  value       = cloudflare_zone.example_com.status
}
