# APM domain for the observability canary (OTLP intake). Created outside
# Terraform in the dedicated Observability compartment; adopted
# 2026-11-23. The compartment itself is managed in terraform/oci
# (iam.tf), the operator policy grant (apm-domains in compartment
# Observability) lives in terraform/oci iam.tf as well.

resource "oci_apm_apm_domain" "main" {
  compartment_id = var.apm_compartment_ocid
  display_name   = "dotfiles-observability"
  description    = "OTLP metrics intake for Dotfiles observability canary data."
  is_free_tier   = true

  lifecycle {
    prevent_destroy = true
  }
}
