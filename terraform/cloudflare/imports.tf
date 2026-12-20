# Import blocks from the 2026-11 adoption, kept as the adoption record;
# they are no-ops now that state is bound.


# --- Zone ---
import {
  to = cloudflare_zone.example_com
  id = "847ba8e1565383f390dd8e67d0b15e41"
}

# --- Zone settings (one import per setting) ---
import {
  for_each = local.zone_settings
  to       = cloudflare_zone_setting.this[each.key]
  id       = "847ba8e1565383f390dd8e67d0b15e41/${each.key}"
}

# --- Zone rulesets ---
import {
  to = cloudflare_ruleset.dynamic_redirect
  id = "zones/847ba8e1565383f390dd8e67d0b15e41/59bd1b1b6bab449c99cc33dd39673d3e"
}
import {
  to = cloudflare_ruleset.firewall_custom
  id = "zones/847ba8e1565383f390dd8e67d0b15e41/563ef35385b34b2096c03a0dc28e0d59"
}

# --- DNSSEC / Universal SSL / Bot Management ---
import {
  to = cloudflare_zone_dnssec.this
  id = "847ba8e1565383f390dd8e67d0b15e41"
}
import {
  to = cloudflare_universal_ssl_setting.this
  id = "847ba8e1565383f390dd8e67d0b15e41"
}
import {
  to = cloudflare_bot_management.this
  id = "847ba8e1565383f390dd8e67d0b15e41"
}

# --- Email Routing ---
import {
  to = cloudflare_email_routing_settings.this
  id = "847ba8e1565383f390dd8e67d0b15e41"
}
import {
  to = cloudflare_email_routing_dns.this
  id = "847ba8e1565383f390dd8e67d0b15e41"
}
import {
  to = cloudflare_email_routing_catch_all.this
  id = "847ba8e1565383f390dd8e67d0b15e41"
}
import {
  to = cloudflare_email_routing_address.gmail
  id = "f1951e895caac3e3bbcc1b5bcfe1d74a/7950f14a236d4a87a88f05958eff43ef"
}
import {
  to = cloudflare_email_routing_address.proton_secondary
  id = "f1951e895caac3e3bbcc1b5bcfe1d74a/1a99595867214e8d85bde0cc2463da2f"
}
import {
  to = cloudflare_email_routing_address.proton_primary
  id = "f1951e895caac3e3bbcc1b5bcfe1d74a/7e79ac2d08ac4d90a26698a6085f0d35"
}
import {
  to = cloudflare_email_routing_rule.postmaster
  id = "847ba8e1565383f390dd8e67d0b15e41/cc6eb90b57a04492a8f19004b670660a"
}
import {
  to = cloudflare_email_routing_rule.hostmaster
  id = "847ba8e1565383f390dd8e67d0b15e41/6a9d6e78a8d54b709ba77d52d2adacaf"
}
import {
  to = cloudflare_email_routing_rule.webmaster
  id = "847ba8e1565383f390dd8e67d0b15e41/57f56814b00e47a1954ae7c18253ea9f"
}
import {
  to = cloudflare_email_routing_rule.abuse
  id = "847ba8e1565383f390dd8e67d0b15e41/6b6d1b314a5f4f9cb5ec13f88e6783cd"
}
import {
  to = cloudflare_email_routing_rule.security
  id = "847ba8e1565383f390dd8e67d0b15e41/9f98d5cc35d849d5a85626cc0d1b8360"
}
import {
  to = cloudflare_email_routing_rule.tor
  id = "847ba8e1565383f390dd8e67d0b15e41/70f7543b250f43afa133d43c486db21a"
}
import {
  to = cloudflare_email_routing_rule.copyright
  id = "847ba8e1565383f390dd8e67d0b15e41/575fb47556db4d98b220d7741bbe3dba"
}
import {
  to = cloudflare_email_routing_rule.hey
  id = "847ba8e1565383f390dd8e67d0b15e41/69e1ea5fdcd9459eb11a9124f6f2a47d"
}
import {
  to = cloudflare_email_routing_rule.i
  id = "847ba8e1565383f390dd8e67d0b15e41/63252c1205874847b451923be05f825a"
}
import {
  to = cloudflare_email_routing_rule.ping
  id = "847ba8e1565383f390dd8e67d0b15e41/427b6241e6e1428e8a4b683f586437f3"
}
import {
  to = cloudflare_email_routing_rule.inbox
  id = "847ba8e1565383f390dd8e67d0b15e41/1e7c230ab16a49bcab43d47cf1663dc0"
}
import {
  to = cloudflare_email_routing_rule.hi
  id = "847ba8e1565383f390dd8e67d0b15e41/27ecef26d0454b9c81b3e33f57528f5c"
}
