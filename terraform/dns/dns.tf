# DNS records for saqu.la, generated from the live Cloudflare zone.
#
# Email Routing records (apex MX, SPF, DMARC, DKIM) are intentionally NOT
# managed here: cloudflare_email_routing_dns in terraform/cloudflare owns them.
# Worker-managed records (the AAAA 100:: placeholders with meta.read_only)
# are also excluded; Cloudflare Workers own those.
#
# Keep this file in sync with the live zone. A plan should be No changes.

resource "cloudflare_dns_record" "bridge_a" {
  zone_id = var.zone_id
  name    = "bridge.saqu.la"
  type    = "A"
  content = "203.0.113.9"
  ttl     = 1
  proxied = false
  comment = "Tor Bridge（WebTunnel） いつかmirrorとかなんか中身あるホームページとかに適当にするかも"
}

resource "cloudflare_dns_record" "oci_a" {
  zone_id = var.zone_id
  name    = "oci.saqu.la"
  type    = "A"
  content = "203.0.113.3"
  ttl     = 1
  proxied = false
}

resource "cloudflare_dns_record" "mc_a" {
  zone_id = var.zone_id
  name    = "mc.saqu.la"
  type    = "A"
  content = "203.0.113.12"
  ttl     = 1
  proxied = false
}

resource "cloudflare_dns_record" "tumblr_a" {
  zone_id = var.zone_id
  name    = "tumblr.saqu.la"
  type    = "A"
  content = "203.0.113.4"
  ttl     = 1
  proxied = false
}

resource "cloudflare_dns_record" "lab_wildcard_a" {
  zone_id = var.zone_id
  name    = "*.lab.saqu.la"
  type    = "A"
  content = "100.64.0.12"
  ttl     = 1
  proxied = false
}

resource "cloudflare_dns_record" "lab_example_a" {
  zone_id = var.zone_id
  name    = "lab.example.com.saqu.la"
  type    = "A"
  content = "100.64.0.12"
  ttl     = 1
  proxied = false
}

resource "cloudflare_dns_record" "commonwealth_a" {
  zone_id = var.zone_id
  name    = "commonwealth.saqu.la"
  type    = "A"
  content = "1.1.1.1"
  ttl     = 1
  proxied = false
}

resource "cloudflare_dns_record" "incog_a" {
  zone_id = var.zone_id
  name    = "incog.saqu.la"
  type    = "A"
  content = "1.1.1.1"
  ttl     = 1
  proxied = false
}

resource "cloudflare_dns_record" "mstdn_a" {
  zone_id = var.zone_id
  name    = "mstdn.saqu.la"
  type    = "A"
  content = "1.1.1.1"
  ttl     = 1
  proxied = false
}

resource "cloudflare_dns_record" "note_cname" {
  zone_id = var.zone_id
  name    = "note.saqu.la"
  type    = "CNAME"
  content = "hosting.example.com"
  ttl     = 1
  proxied = false
}

resource "cloudflare_dns_record" "wiki_cname" {
  zone_id = var.zone_id
  name    = "wiki.saqu.la"
  type    = "CNAME"
  content = "hosting.example.com"
  ttl     = 1
  proxied = false
}

resource "cloudflare_dns_record" "atproto_txt" {
  zone_id = var.zone_id
  name    = "_atproto.saqu.la"
  type    = "TXT"
  content = "\"did=did:plc:example\""
  ttl     = 1
  proxied = false
}

resource "cloudflare_dns_record" "discord_txt" {
  zone_id = var.zone_id
  name    = "_discord.saqu.la"
  type    = "TXT"
  content = "dh=example"
  ttl     = 1
  proxied = false
  comment = "Discord 連携"
}

resource "cloudflare_dns_record" "alias_inbox_spf" {
  zone_id = var.zone_id
  name    = "alias-inbox.saqu.la"
  type    = "TXT"
  content = "\"v=spf1 include:_spf.mx.cloudflare.net ~all\""
  ttl     = 1
  proxied = false
}

resource "cloudflare_dns_record" "proton_alias_txt" {
  zone_id = var.zone_id
  name    = "proton-alias.saqu.la"
  type    = "TXT"
  content = "\"ExpectedValidationRecords(recommended='pm-verification=example', allowed=['pm-verification=example', 'sl-verification=example'])\""
  ttl     = 1
  proxied = false
  comment = "Proton Alias"
}

resource "cloudflare_dns_record" "keyoxide_hashed_txt" {
  zone_id = var.zone_id
  name    = "saqu.la"
  type    = "TXT"
  content = "\"example-keyoxide-hash\""
  ttl     = 1
  proxied = false
  comment = "Keyoxide: Hashed Proof"
}

resource "cloudflare_dns_record" "keyoxide_direct_txt" {
  zone_id = var.zone_id
  name    = "saqu.la"
  type    = "TXT"
  content = "\"aspe:keyoxide.org:EXAMPLE\""
  ttl     = 1
  proxied = false
  comment = "Keyoxide: Direct Proof"
}

resource "cloudflare_dns_record" "google_verify_txt" {
  zone_id = var.zone_id
  name    = "saqu.la"
  type    = "TXT"
  content = "\"google-site-verification=example\""
  ttl     = 1
  proxied = false
  comment = "Google Workspace用っぽい　消しても良い"
}

resource "cloudflare_dns_record" "keybase_txt" {
  zone_id = var.zone_id
  name    = "saqu.la"
  type    = "TXT"
  content = "\"keybase-site-verification=example\""
  ttl     = 1
  proxied = false
  comment = "keybase"
}

resource "cloudflare_dns_record" "apex_spf_reject_txt" {
  zone_id = var.zone_id
  name    = "saqu.la"
  type    = "TXT"
  content = "\"v=spf1 -all\""
  ttl     = 1
  proxied = false
}
