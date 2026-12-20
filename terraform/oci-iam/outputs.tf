output "compartment_id" {
  description = "AlwaysFreeCompaerment OCID."
  value       = local.compartment_id
}

output "compose_secrets_vault_id" {
  description = "compose-secrets Vault OCID."
  value       = oci_kms_vault.compose_secrets.id
}

output "compose_secrets_key_id" {
  description = "compose-secrets encryption key OCID."
  value       = oci_kms_key.compose_secrets.id
}
