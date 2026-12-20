# Email Routing. Measured live 2026-11-22.
# All rules forward to user@example.com. Handle with care: mistakes break mail.
# The alias-inbox subdomain's MX/SPF records are plain dns_record
# resources in dns.tf (cloudflare_email_routing_dns covers the apex only).

resource "cloudflare_email_routing_settings" "this" {
  zone_id            = var.zone_id
  support_subaddress = true
}

# Manages the apex Email Routing DNS records (MX x3, SPF, DMARC, DKIM).
# Do NOT also declare those as cloudflare_dns_record.
resource "cloudflare_email_routing_dns" "this" {
  zone_id = var.zone_id
}

# Destination addresses (account level, all verified)
resource "cloudflare_email_routing_address" "gmail" {
  account_id = var.account_id
  email      = "user@example.com"
}

resource "cloudflare_email_routing_address" "proton_secondary" {
  account_id = var.account_id
  email      = "user+alt@example.com"
}

resource "cloudflare_email_routing_address" "proton_primary" {
  account_id = var.account_id
  email      = "user@example.com"
}

# Routing rules: 12 literal rules, all forward to user@example.com
resource "cloudflare_email_routing_rule" "postmaster" {
  zone_id  = var.zone_id
  name     = ""
  enabled  = true
  matchers = [{ type = "literal", field = "to", value = "postmaster@example.com" }]
  actions  = [{ type = "forward", value = ["user@example.com"] }]
  priority = 0
}

resource "cloudflare_email_routing_rule" "hostmaster" {
  zone_id  = var.zone_id
  name     = ""
  enabled  = true
  matchers = [{ type = "literal", field = "to", value = "hostmaster@example.com" }]
  actions  = [{ type = "forward", value = ["user@example.com"] }]
  priority = 0
}

resource "cloudflare_email_routing_rule" "webmaster" {
  zone_id  = var.zone_id
  name     = ""
  enabled  = true
  matchers = [{ type = "literal", field = "to", value = "webmaster@example.com" }]
  actions  = [{ type = "forward", value = ["user@example.com"] }]
  priority = 0
}

resource "cloudflare_email_routing_rule" "abuse" {
  zone_id  = var.zone_id
  name     = ""
  enabled  = true
  matchers = [{ type = "literal", field = "to", value = "abuse@example.com" }]
  actions  = [{ type = "forward", value = ["user@example.com"] }]
  priority = 0
}

resource "cloudflare_email_routing_rule" "security" {
  zone_id  = var.zone_id
  name     = ""
  enabled  = true
  matchers = [{ type = "literal", field = "to", value = "security@example.com" }]
  actions  = [{ type = "forward", value = ["user@example.com"] }]
  priority = 0
}

resource "cloudflare_email_routing_rule" "tor" {
  zone_id  = var.zone_id
  name     = ""
  enabled  = true
  matchers = [{ type = "literal", field = "to", value = "tor@example.com" }]
  actions  = [{ type = "forward", value = ["user@example.com"] }]
  priority = 0
}

resource "cloudflare_email_routing_rule" "copyright" {
  zone_id  = var.zone_id
  name     = ""
  enabled  = true
  matchers = [{ type = "literal", field = "to", value = "copyright@example.com" }]
  actions  = [{ type = "forward", value = ["user@example.com"] }]
  priority = 0
}

resource "cloudflare_email_routing_rule" "hey" {
  zone_id  = var.zone_id
  name     = ""
  enabled  = true
  matchers = [{ type = "literal", field = "to", value = "hey@example.com" }]
  actions  = [{ type = "forward", value = ["user@example.com"] }]
  priority = 0
}

resource "cloudflare_email_routing_rule" "i" {
  zone_id  = var.zone_id
  name     = "Rule created at 2025-05-07T17:53:11.970Z"
  enabled  = true
  matchers = [{ type = "literal", field = "to", value = "i@example.com" }]
  actions  = [{ type = "forward", value = ["user@example.com"] }]
  priority = 0
}

resource "cloudflare_email_routing_rule" "ping" {
  zone_id  = var.zone_id
  name     = "Rule created at 2025-04-27T17:04:54.095Z"
  enabled  = true
  matchers = [{ type = "literal", field = "to", value = "ping@example.com" }]
  actions  = [{ type = "forward", value = ["user@example.com"] }]
  priority = 0
}

resource "cloudflare_email_routing_rule" "inbox" {
  zone_id  = var.zone_id
  name     = "Rule created at 2025-04-27T17:03:14.149Z"
  enabled  = true
  matchers = [{ type = "literal", field = "to", value = "inbox@example.com" }]
  actions  = [{ type = "forward", value = ["user@example.com"] }]
  priority = 0
}

resource "cloudflare_email_routing_rule" "hi" {
  zone_id  = var.zone_id
  name     = "Rule created at 2025-04-27T17:02:39.233Z"
  enabled  = true
  matchers = [{ type = "literal", field = "to", value = "hi@example.com" }]
  actions  = [{ type = "forward", value = ["user@example.com"] }]
  priority = 0
}

resource "cloudflare_email_routing_catch_all" "this" {
  zone_id  = var.zone_id
  name     = ""
  enabled  = true
  matchers = [{ type = "all" }]
  actions  = [{ type = "forward", value = ["user@example.com"] }]
}
