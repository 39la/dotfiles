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

variable "always_free_compartment_ocid" {
  description = "AlwaysFreeCompaerment OCID managed by the oci-iam root."
  type        = string

  validation {
    condition     = can(regex("^ocid1\\.compartment\\.", var.always_free_compartment_ocid))
    error_message = "Set an OCI compartment OCID."
  }
}
