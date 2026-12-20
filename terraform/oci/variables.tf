variable "region" {
  description = "OCI region used by the workload."
  type        = string
  default     = "ap-osaka-1"
}

variable "proxy_pool_size" {
  description = "Reserved public IP addresses to create for the proxy pool."
  type        = number
  default     = 20

  validation {
    condition     = var.proxy_pool_size >= 0 && var.proxy_pool_size <= 20 && floor(var.proxy_pool_size) == var.proxy_pool_size
    error_message = "proxy_pool_sizeは0から20までの整数にしてください。"
  }
}

variable "availability_domain" {
  description = "Availability domain of the existing Arm instance and volumes."
  type        = string
}

variable "image_ocid" {
  description = "Ubuntu 24.04 ARM image OCID used by the existing instance."
  type        = string
}

variable "dns_view_ocid" {
  description = "Private DNS view OCID containing the imported zones."
  type        = string
}

variable "boot_volume_ocid" {
  description = "Existing boot volume OCID used as the boot volume source."
  type        = string
}

variable "bastion_client_cidr_block_allow_list" {
  description = "Public client CIDRs allowed to create temporary OCI Bastion sessions."
  type        = list(string)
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
