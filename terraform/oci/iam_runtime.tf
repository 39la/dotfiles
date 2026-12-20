# Instance-principal access for the workload host. These policies are not
# operator credentials: they are attached to the dynamic group that matches
# the OCI instance itself.

resource "oci_identity_dynamic_group" "compose_runtime" {
  provider       = oci.iam
  compartment_id = var.tenancy_ocid
  name           = "compose-runtime"
  description    = "oci-arm instance for compose-runtime secret fetch (spike 2026-11-23)"
  matching_rule  = "instance.id = '${oci_core_instance.main.id}'"

  lifecycle {
    prevent_destroy = true
  }
}

variable "compose_runtime_secret_ocids" {
  description = "Vault secret OCIDs that compose-runtime may read. Must match the vaultSecretId values in compose/observability/service.json."
  type        = list(string)

  validation {
    condition = (
      length(var.compose_runtime_secret_ocids) > 0 &&
      alltrue([for id in var.compose_runtime_secret_ocids : can(regex("^ocid1\\.vaultsecret\\.", id))])
    )
    error_message = "Set at least one OCI Vault secret OCID."
  }
}

locals {
  compose_runtime_secret_condition = join(", ", formatlist("target.secret.id = '%s'", var.compose_runtime_secret_ocids))
}

resource "oci_identity_policy" "compose_runtime_secrets" {
  provider       = oci.iam
  compartment_id = var.tenancy_ocid
  name           = "compose-runtime-secrets"
  description    = "compose-runtime instance principal: read secret bundles (spike 2026-11-23)"
  statements = [
    "Allow dynamic-group compose-runtime to read secret-bundles in compartment id ${local.compartment_id} where any {${local.compose_runtime_secret_condition}}",
    "Allow dynamic-group compose-runtime to read vaults in compartment id ${local.compartment_id} where target.vault.id = '${oci_kms_vault.compose_secrets.id}'",
    "Allow dynamic-group compose-runtime to use keys in compartment id ${local.compartment_id} where target.key.id = '${oci_kms_key.compose_secrets.id}'",
  ]

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_identity_policy" "instance_monitoring" {
  provider       = oci.iam
  compartment_id = var.tenancy_ocid
  name           = "instance-monitoring-read"
  description    = "oci-arm instance principal: read metrics for the Grafana OCI datasource (2026-11-23)"
  statements = [
    "Allow dynamic-group compose-runtime to read metrics in tenancy",
  ]

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_identity_policy" "instance_observability_read" {
  provider       = oci.iam
  compartment_id = var.tenancy_ocid
  name           = "instance-observability-read"
  description    = "oci-arm instance principal: read usage reports, logs and audit events for the FinOps / flow-log / audit pollers (design 2026-11-24)"
  statements = [
    "Allow dynamic-group compose-runtime to read usage-reports in tenancy",
    "Allow dynamic-group compose-runtime to read log-groups in tenancy",
    "Allow dynamic-group compose-runtime to read log-content in tenancy",
    "Allow dynamic-group compose-runtime to read audit-events in tenancy",
  ]

  lifecycle {
    prevent_destroy = true
  }
}
