# Zone itself. Import first (see imports.tf); do NOT create from scratch.
# Provider v5 shape, confirmed against generated config at adoption.
resource "cloudflare_zone" "example_com" {
  account = {
    id = var.account_id
  }
  name = var.zone_name
  type = "full"

  lifecycle {
    prevent_destroy = true
  }
}

# DNSSEC, Universal SSL and Bot Management live in security.tf.
