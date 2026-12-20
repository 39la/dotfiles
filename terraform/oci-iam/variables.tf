variable "region" {
  description = "OCI region used by the workload."
  type        = string
  default     = "ap-osaka-1"
}

variable "tenancy_ocid" {
  description = "Tenancy OCID。"
  type        = string
}

variable "managed_compartment_ocid" {
  description = "既存のManagedCompartmentForPaaS OCID。"
  type        = string
}

variable "psm_root_policy_statements" {
  description = "import済みのservice-owned PSM policy statements。"
  type        = list(string)
  sensitive   = true
}

variable "psm_managed_compartment_policy_statements" {
  description = "import済みのservice-owned PSM compartment policy statements。"
  type        = list(string)
  sensitive   = true
}

variable "iam_user_ocid" {
  description = "terraform-iam user OCID (TF_VAR_iam_user_ocid, ~/.config/dotfiles-terraform/oci-iam.env)."
  type        = string
}

variable "iam_fingerprint" {
  description = "terraform-iam API key fingerprint (TF_VAR_iam_fingerprint)."
  type        = string
}

variable "iam_private_key_path" {
  description = "terraform-iam API private key path (TF_VAR_iam_private_key_path)."
  type        = string
  sensitive   = true
}

variable "iam_private_key_password" {
  description = "terraform-iam API key passphrase, empty when unencrypted (TF_VAR_iam_private_key_password)."
  type        = string
  sensitive   = true
  default     = ""
}

variable "compose_runtime_instance_ocid" {
  description = "Workload instance OCID matched by the compose-runtime dynamic group. Copy terraform/oci output instance_id."
  type        = string

  validation {
    condition     = can(regex("^ocid1\\.instance\\.", var.compose_runtime_instance_ocid))
    error_message = "Set an OCI instance OCID."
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
