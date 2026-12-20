# OCI Vault stack for compose runtime secrets (created by CLI spike
# 2026-11-23, adopted into Terraform 2026-11-23). Managed through the
# oci.iam provider: the TerraformIam policy carries vaults/keys/secrets
# management scoped to the AlwaysFreeCompaerment compartment.
# Secret VALUES are never managed here: content is rotated out of band
# and secret_content is ignore_changes so no plaintext lands in state.

resource "oci_kms_vault" "compose_secrets" {
  provider       = oci.iam
  compartment_id = local.compartment_id
  display_name   = "compose-secrets"
  vault_type     = "DEFAULT"

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_kms_key" "compose_secrets" {
  provider            = oci.iam
  compartment_id      = local.compartment_id
  display_name        = "compose-secrets-key"
  management_endpoint = oci_kms_vault.compose_secrets.management_endpoint
  protection_mode     = "SOFTWARE"

  key_shape {
    algorithm = "AES"
    length    = 32
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_vault_secret" "spike_test" {
  provider       = oci.iam
  compartment_id = local.compartment_id
  secret_name    = "spike-test"
  description    = "instance principal spike test"
  key_id         = oci_kms_key.compose_secrets.id
  vault_id       = oci_kms_vault.compose_secrets.id

  secret_content {
    content_type = "BASE64"
    content      = "dGVzdA=="
    stage        = "CURRENT"
  }

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [secret_content]
  }
}
