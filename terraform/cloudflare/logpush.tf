# Observability: Logpush of HTTP request logs to Cloudflare R2 (raw log
# preservation). The R2 bucket "cf-logs" and its dedicated R2 token were
# created via API on 2026-11-22; the bucket itself is account-level and is
# NOT managed by this root (the zone-scoped token has no R2 permissions).
# destination_conf embeds the R2 secret access key: it is supplied only
# via TF_VAR_logpush_destination_conf at run time and lives in state.
# NOTE: the original plan was OCI Object Storage, but OCI's S3-compat
# virtual-host endpoint fails TLS from Cloudflare's writer and the
# vhcompat endpoint does not see the bucket, so R2 is the destination.

variable "logpush_destination_conf" {
  description = "Logpush destination_conf for the cf-logs R2 bucket (contains the R2 secret access key). Leave empty to skip the job."
  type        = string
  sensitive   = true
  default     = ""
}

resource "cloudflare_logpush_job" "http_requests" {
  count            = var.logpush_destination_conf == "" ? 0 : 1
  zone_id          = var.zone_id
  name             = "saqu.la http_requests to R2"
  dataset          = "http_requests"
  destination_conf = var.logpush_destination_conf
  enabled          = true
}
