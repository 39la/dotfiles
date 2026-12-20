resource "cloudflare_zone_dnssec" "this" {
  zone_id = var.zone_id
  status  = "active"
}

resource "cloudflare_universal_ssl_setting" "this" {
  zone_id = var.zone_id
  enabled = true
}

resource "cloudflare_bot_management" "this" {
  zone_id               = var.zone_id
  enable_js             = true
  fight_mode            = true
  crawler_protection    = "enabled"
  ai_bots_protection    = "disabled"
  is_robots_txt_managed = true
}
