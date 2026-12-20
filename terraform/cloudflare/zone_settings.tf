# Zone settings, measured live via cf API on 2026-11-19.
# v5 manages each setting as its own cloudflare_zone_setting resource.
# Import ID format: "<zone_id>/<setting_id>".
# Settings whose API value could not be read (respect_strong_etag,
# zero_rtt) are intentionally omitted.

locals {
  zone_settings = {
    ssl                             = "strict"
    always_use_https                = "on"
    min_tls_version                 = "1.3"
    tls_1_3                         = "zrt"
    http3                           = "on"
    automatic_https_rewrites        = "on"
    security_level                  = "low"
    browser_check                   = "on"
    rocket_loader                   = "off"
    cache_level                     = "aggressive"
    development_mode                = "off"
    pseudo_ipv4                     = "off"
    ipv6                            = "on"
    polish                          = "off"
    mirage                          = "off"
    early_hints                     = "off"
    brotli                          = "on"
    websockets                      = "on"
    opportunistic_encryption        = "on"
    opportunistic_onion             = "on"
    http2                           = "on"
    origin_error_page_pass_thru     = "off"
    response_buffering              = "off"
    true_client_ip_header           = "off"
    waf                             = "off"
    ip_geolocation                  = "on"
    hotlink_protection              = "on"
    email_obfuscation               = "on"
    server_side_exclude             = "on"
    cname_flattening                = "flatten_at_root"
    automatic_platform_optimization = "off"
    prefetch_preload                = "off"
    tls_client_auth                 = "off"
    # Numeric settings
    challenge_ttl      = 1800
    max_upload         = 100
    proxy_read_timeout = "125"
  }
}

resource "cloudflare_zone_setting" "this" {
  for_each = local.zone_settings

  zone_id    = var.zone_id
  setting_id = each.key
  value      = each.value
}
